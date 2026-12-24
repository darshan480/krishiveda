import 'dart:convert';
import 'dart:io';

import '../../agents/orchestrator/agricultural_event.dart';
import '../../data/models/service_models.dart';
import '../../data/models/supporting_models.dart';
import '../../data/repositories/sqlite_notification_repository.dart';
import '../../data/repositories/sqlite_services_repository.dart';

/// Result of querying a mandi market price provider.
class MandiFetchResult {
  const MandiFetchResult({
    required this.success,
    required this.prices,
    this.requiresApiKey = false,
    this.expandedRegion = false,
    this.fromCache = false,
    this.message,
  });

  final bool success;
  final List<MandiPriceCache> prices;
  final bool requiresApiKey;
  final bool expandedRegion;
  final bool fromCache;
  final String? message;
}

/// Official agricultural market price provider interface (data.gov.in / AGMARKNET).
abstract interface class MandiPriceProvider {
  bool get isConfigured;
  Future<MandiFetchResult> fetchPrices({
    String? commodity,
    String? state,
    String? district,
    String? market,
  });
}

/// Official data.gov.in AGMARKNET integration adapter.
///
/// Prefers the authenticated FastAPI backend (`/integrations/mandi`, where
/// `DATA_GOV_API_KEY` stays securely in `backend/.env`), and also supports an
/// optional `--dart-define=DATA_GOV_API_KEY` fallback. Never fabricates prices.
class DataGovMandiPriceProvider implements MandiPriceProvider {
  DataGovMandiPriceProvider({
    this.apiKey = const String.fromEnvironment('DATA_GOV_API_KEY'),
    String? backendUrl,
    String? backendToken,
    this.servicesRepository,
    this.notificationRepository,
    AgriculturalEventProcessor? eventProcessor,
    this.timeout = const Duration(seconds: 15),
  })  : backendUrl = (backendUrl ??
                const String.fromEnvironment(
                  'AI_BACKEND_URL',
                  defaultValue: 'http://127.0.0.1:8000',
                ))
            .replaceAll(RegExp(r'/$'), ''),
        backendToken = backendToken ??
            const String.fromEnvironment(
              'AI_BACKEND_TOKEN',
              defaultValue: 'krishiveda-local-dev-token',
            ),
        _eventProcessor = eventProcessor ?? AgriculturalEventProcessor();

  final String apiKey;
  final String backendUrl;
  final String backendToken;
  final SqliteServicesRepository? servicesRepository;
  final SqliteNotificationRepository? notificationRepository;
  final AgriculturalEventProcessor _eventProcessor;
  final Duration timeout;

  /// Official Data.gov.in documented public sample API key (10 records/call).
  static const String publicSampleApiKey =
      '579b464db66ec23bdd000001cdd3946e44ce4aad7209ff7b23ac571b';

  @override
  bool get isConfigured => true;

  @override
  Future<MandiFetchResult> fetchPrices({
    String? commodity,
    String? state,
    String? district,
    String? market,
    List<String> prioritizeCommodities = const <String>[],
    String? ownerId,
  }) async {
    MandiFetchResult? liveResult;
    if (backendUrl.isNotEmpty && backendToken.isNotEmpty) {
      liveResult = await _fetchViaBackend(
        commodity: commodity,
        state: state,
        district: district,
        market: market,
      );
      // Expand search region if nearby district/market returned empty.
      if (liveResult.success &&
          liveResult.prices.isEmpty &&
          ((district != null && district.trim().isNotEmpty) ||
              (market != null && market.trim().isNotEmpty) ||
              (state != null && state.trim().isNotEmpty))) {
        MandiFetchResult expanded = state != null && state.trim().isNotEmpty
            ? await _fetchViaBackend(commodity: commodity, state: state)
            : const MandiFetchResult(success: false, prices: <MandiPriceCache>[]);
        if (!expanded.success || expanded.prices.isEmpty) {
          expanded = await _fetchViaBackend(commodity: commodity);
        }
        if ((!expanded.success || expanded.prices.isEmpty) &&
            commodity != null &&
            commodity.trim().isNotEmpty) {
          expanded = await _fetchViaBackend();
        }
        if (expanded.success && expanded.prices.isNotEmpty) {
          liveResult = MandiFetchResult(
            success: true,
            prices: expanded.prices,
            expandedRegion: true,
            message:
                'Showing latest verified AGMARKNET markets.',
          );
        }
      }
    }

    if (liveResult == null || !liveResult.success) {
      final String effectiveKey =
          apiKey.trim().isNotEmpty ? apiKey.trim() : publicSampleApiKey;
      final bool isSample = apiKey.trim().isEmpty;
      liveResult = await _fetchDirectDataGov(
        commodity: commodity,
        state: state,
        district: district,
        market: market,
        keyToUse: effectiveKey,
        isSampleKey: isSample,
      );
      if (liveResult.success &&
          liveResult.prices.isEmpty &&
          ((district != null && district.trim().isNotEmpty) ||
              (market != null && market.trim().isNotEmpty) ||
              (state != null && state.trim().isNotEmpty))) {
        final MandiFetchResult expanded = await _fetchDirectDataGov(
          commodity: commodity,
          keyToUse: effectiveKey,
          isSampleKey: isSample,
        );
        if (expanded.success && expanded.prices.isNotEmpty) {
          liveResult = MandiFetchResult(
            success: true,
            prices: expanded.prices,
            expandedRegion: true,
            message:
                'No records in ${market ?? district ?? state}; showing latest verified AGMARKNET markets.',
          );
        }
      }
    }

    if (liveResult.success) {
      final List<MandiPriceCache> sorted = _prioritizeCrops(
        liveResult.prices,
        prioritizeCommodities,
      );
      if (servicesRepository != null && sorted.isNotEmpty) {
        await servicesRepository!.upsertMandiPrices(sorted);
        if (ownerId != null && ownerId.trim().isNotEmpty) {
          await evaluatePriceAlerts(ownerId: ownerId, latestPrices: sorted);
        }
      }
      return MandiFetchResult(
        success: true,
        prices: sorted,
        expandedRegion: liveResult.expandedRegion,
        message: liveResult.message,
      );
    }

    // Offline or missing key: return local SQLite cache honestly.
    if (servicesRepository != null) {
      final List<MandiPriceCache> cached =
          await servicesRepository!.listCachedMandiPrices(query: commodity);
      final List<MandiPriceCache> sorted = _prioritizeCrops(
        cached,
        prioritizeCommodities,
      );
      return MandiFetchResult(
        success: false,
        prices: sorted,
        requiresApiKey: liveResult.requiresApiKey,
        fromCache: true,
        message: liveResult.message ??
            'Offline or AGMARKNET unavailable. Showing local cached records only.',
      );
    }

    return liveResult;
  }

  Future<MandiFetchResult> _fetchViaBackend({
    String? commodity,
    String? state,
    String? district,
    String? market,
  }) async {
    final HttpClient client = HttpClient()..connectionTimeout = timeout;
    try {
      final Map<String, String> qp = <String, String>{'limit': '40'};
      if (commodity != null && commodity.trim().isNotEmpty) {
        qp['commodity'] = commodity.trim();
      }
      if (state != null && state.trim().isNotEmpty) {
        qp['state'] = state.trim();
      }
      if (district != null && district.trim().isNotEmpty) {
        qp['district'] = district.trim();
      }
      if (market != null && market.trim().isNotEmpty) {
        qp['market'] = market.trim();
      }
      final Uri uri =
          Uri.parse('$backendUrl/integrations/mandi').replace(queryParameters: qp);
      final HttpClientRequest req = await client.getUrl(uri).timeout(timeout);
      req.headers.set('Authorization', 'Bearer $backendToken');
      final HttpClientResponse resp = await req.close().timeout(timeout);
      final String body = await resp.transform(utf8.decoder).join().timeout(timeout);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        return MandiFetchResult(
          success: false,
          prices: const <MandiPriceCache>[],
          message: 'Backend mandi endpoint returned HTTP ${resp.statusCode}.',
        );
      }
      final Map<String, dynamic> data =
          jsonDecode(body) as Map<String, dynamic>;
      final bool success = data['success'] == true;
      final bool requiresKey = data['requires_api_key'] == true;
      final bool usingSample = data['using_sample_key'] == true;
      final List<dynamic> rawRecords =
          (data['records'] as List<dynamic>?) ?? const <dynamic>[];
      final DateTime now = DateTime.now().toUtc();
      final DateTime expires = now.add(const Duration(hours: 12));
      final List<MandiPriceCache> items = rawRecords
          .whereType<Map<String, dynamic>>()
          .map((Map<String, dynamic> r) {
        return MandiPriceCache(
          commodity: (r['commodity'] as String?) ?? '',
          variety: r['variety'] as String?,
          grade: r['grade'] as String?,
          marketName: (r['market'] as String?) ?? '',
          district: r['district'] as String?,
          state: r['state'] as String?,
          minPricePaise: (r['min_price_paise'] as num?)?.toInt() ?? 0,
          maxPricePaise: (r['max_price_paise'] as num?)?.toInt() ?? 0,
          modalPricePaise: (r['modal_price_paise'] as num?)?.toInt() ?? 0,
          unitName: (r['unit'] as String?) ?? 'quintal',
          reportedDate: r['reported_date'] as String?,
          fetchedAt: now,
          expiresAt: expires,
          isDemoData: false,
          sourceLabel: usingSample ? 'agmarknet_sample' : 'agmarknet_api',
        );
      }).toList();

      return MandiFetchResult(
        success: success,
        prices: items,
        requiresApiKey: requiresKey,
        message: data['message'] as String?,
      );
    } catch (e) {
      return MandiFetchResult(
        success: false,
        prices: const <MandiPriceCache>[],
        message: 'Mandi backend unreachable: $e',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<MandiFetchResult> _fetchDirectDataGov({
    String? commodity,
    String? state,
    String? district,
    String? market,
    required String keyToUse,
    bool isSampleKey = false,
  }) async {
    final HttpClient client = HttpClient()..connectionTimeout = timeout;
    try {
      final Map<String, String> qp = <String, String>{
        'api-key': keyToUse,
        'format': 'json',
        'limit': isSampleKey ? '10' : '40',
      };
      if (commodity != null && commodity.trim().isNotEmpty) {
        qp['filters[commodity]'] = commodity.trim();
      }
      if (state != null && state.trim().isNotEmpty) {
        qp['filters[state]'] = state.trim();
      }
      if (district != null && district.trim().isNotEmpty) {
        qp['filters[district]'] = district.trim();
      }
      if (market != null && market.trim().isNotEmpty) {
        qp['filters[market]'] = market.trim();
      }
      final Uri uri = Uri.https(
        'api.data.gov.in',
        '/resource/9ef84268-d588-465a-a308-a864a43d0070',
        qp,
      );
      final HttpClientRequest req = await client.getUrl(uri).timeout(timeout);
      final HttpClientResponse resp = await req.close().timeout(timeout);
      final String body = await resp.transform(utf8.decoder).join().timeout(timeout);
      if (resp.statusCode != 200) {
        return MandiFetchResult(
          success: false,
          prices: const <MandiPriceCache>[],
          message: 'AGMARKNET returned HTTP ${resp.statusCode}.',
        );
      }
      final Map<String, dynamic> data =
          jsonDecode(body) as Map<String, dynamic>;
      final List<dynamic> records =
          (data['records'] as List<dynamic>?) ?? const <dynamic>[];
      final DateTime now = DateTime.now().toUtc();
      final DateTime expires = now.add(const Duration(hours: 12));
      final List<MandiPriceCache> items = <MandiPriceCache>[];
      for (final dynamic raw in records) {
        if (raw is! Map<String, dynamic>) continue;
        final int? minP = _toPaise(raw['min_price']);
        final int? maxP = _toPaise(raw['max_price']);
        final int? modP = _toPaise(raw['modal_price']);
        if (minP == null && maxP == null && modP == null) continue;
        items.add(
          MandiPriceCache(
            commodity: (raw['commodity'] ?? '').toString().trim(),
            variety: (raw['variety'] as String?)?.trim(),
            grade: (raw['grade'] as String?)?.trim(),
            marketName: (raw['market'] ?? '').toString().trim(),
            district: (raw['district'] as String?)?.trim(),
            state: (raw['state'] as String?)?.trim(),
            minPricePaise: minP ?? modP ?? 0,
            maxPricePaise: maxP ?? modP ?? 0,
            modalPricePaise: modP ?? minP ?? maxP ?? 0,
            unitName: 'quintal',
            reportedDate: (raw['arrival_date'] as String?)?.trim(),
            fetchedAt: now,
            expiresAt: expires,
            isDemoData: false,
            sourceLabel: isSampleKey ? 'agmarknet_sample' : 'agmarknet_api',
          ),
        );
      }
      return MandiFetchResult(
        success: true,
        prices: items,
        message: isSampleKey
            ? 'Retrieved official AGMARKNET records via Data.gov.in public sample key (10-record limit).'
            : null,
      );
    } catch (e) {
      return MandiFetchResult(
        success: false,
        prices: const <MandiPriceCache>[],
        message: 'Direct AGMARKNET request failed: $e',
      );
    } finally {
      client.close(force: true);
    }
  }

  /// Evaluates active target-price & % change alerts against newly fetched daily
  /// AGMARKNET records and emits deduplicated local notifications.
  Future<int> evaluatePriceAlerts({
    required String ownerId,
    required List<MandiPriceCache> latestPrices,
  }) async {
    if (servicesRepository == null || notificationRepository == null) return 0;
    final List<MandiPriceAlert> alerts =
        await servicesRepository!.listMandiPriceAlerts(ownerId);
    if (alerts.isEmpty || latestPrices.isEmpty) return 0;

    int triggeredCount = 0;
    final DateTime now = DateTime.now().toUtc();
    for (final MandiPriceAlert alert in alerts) {
      final String targetComm = alert.commodity.trim().toLowerCase();
      final String? targetMkt = alert.marketName?.trim().toLowerCase();

      for (final MandiPriceCache price in latestPrices) {
        if (!price.commodity.toLowerCase().contains(targetComm)) continue;
        if (targetMkt != null &&
            targetMkt.isNotEmpty &&
            !price.marketName.toLowerCase().contains(targetMkt)) {
          continue;
        }

        final bool hitTarget = alert.targetPricePaise != null &&
            price.modalPricePaise >= alert.targetPricePaise!;

        double? changePct;
        if (alert.changeThresholdPct != null) {
          final List<MandiPriceCache> history =
              await servicesRepository!.listHistoricalMandiPrices(
            commodity: price.commodity,
            marketName: price.marketName,
          );
          changePct =
              servicesRepository!.computeMandiPriceChangePct(price, history);
        }
        final bool hitChange = alert.changeThresholdPct != null &&
            changePct != null &&
            changePct.abs() >= alert.changeThresholdPct!;

        if (!hitTarget && !hitChange) continue;

        final String dateKey = price.reportedDate ?? now.toIso8601String().substring(0, 10);
        final AgriculturalEvent ev = AgriculturalEvent(
          type: AgriculturalEventType.marketPriceOpportunity,
          ownerId: ownerId,
          dedupKey: 'mandi_alert_${alert.id}_${price.marketName}_$dateKey',
        );
        if (!_eventProcessor.markProcessedIfNew(ev)) continue;

        final String modalInr = (price.modalPricePaise / 100.0).toStringAsFixed(0);
        final String reason = hitTarget
            ? 'reached target (INR $modalInr/${price.unitName})'
            : 'changed by ${changePct!.toStringAsFixed(1)}% (INR $modalInr/${price.unitName})';

        await notificationRepository!.createNotification(
          NotificationRecord(
            ownerId: ownerId,
            userId: ownerId,
            title: 'Mandi Price Alert: ${price.commodity}',
            body:
                '${price.commodity} at ${price.marketName} $reason (daily AGMARKNET report: ${price.reportedDate ?? 'latest'}).',
            category: 'mandi_alert',
            isVoiceAlert: true,
          ),
        );
        await servicesRepository!.markMandiAlertTriggered(alert.id, now);
        triggeredCount++;
        break;
      }
    }
    return triggeredCount;
  }

  List<MandiPriceCache> _prioritizeCrops(
    List<MandiPriceCache> prices,
    List<String> crops,
  ) {
    if (crops.isEmpty || prices.isEmpty) return prices;
    final List<String> lower =
        crops.map((String c) => c.trim().toLowerCase()).where((c) => c.isNotEmpty).toList();
    final List<MandiPriceCache> copy = List<MandiPriceCache>.from(prices);
    copy.sort((MandiPriceCache a, MandiPriceCache b) {
      final bool aMatch = lower.any((c) => a.commodity.toLowerCase().contains(c));
      final bool bMatch = lower.any((c) => b.commodity.toLowerCase().contains(c));
      if (aMatch == bMatch) return 0;
      return aMatch ? -1 : 1;
    });
    return copy;
  }

  int? _toPaise(Object? raw) {
    if (raw == null) return null;
    final double? rupees = double.tryParse(raw.toString().replaceAll(',', '').trim());
    if (rupees == null || rupees < 0) return null;
    return (rupees * 100).round();
  }
}
