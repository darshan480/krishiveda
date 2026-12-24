import 'dart:convert';
import 'dart:io';

import '../../agents/orchestrator/agricultural_event.dart';
import '../../data/models/farm_model.dart';
import '../../data/models/service_models.dart';
import '../../data/models/supporting_models.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/sqlite_notification_repository.dart';
import '../../data/repositories/sqlite_services_repository.dart';

enum SchemeEligibilityStatus {
  potentiallyEligible('Potentially eligible'),
  potentiallyNotEligible('Potentially not eligible'),
  insufficientInformation('Insufficient information'),
  requiresOfficialVerification('Requires official verification');

  const SchemeEligibilityStatus(this.label);
  final String label;
}

class SchemeFetchResult {
  const SchemeFetchResult({
    required this.success,
    required this.schemes,
    this.pibUpdates = const <Map<String, String>>[],
    this.pibLive = false,
    this.newlyVerifiedCount = 0,
    this.message,
  });

  final bool success;
  final List<GovernmentScheme> schemes;
  final List<Map<String, String>> pibUpdates;
  final bool pibLive;
  final int newlyVerifiedCount;
  final String? message;
}

/// Dynamic government scheme retrieval, eligibility comparison, and daily
/// monitoring service.
///
/// Android scheduling limitation note: Periodic background execution via
/// Android WorkManager is subject to OEM battery optimization / Doze mode and
/// requires native WorkManager registration on Android; this service therefore
/// executes daily-throttled checks on app launch/resume as well as manual
/// refresh, deduplicating notifications with [AgriculturalEventProcessor].
class GovernmentSchemeService {
  GovernmentSchemeService({
    String? backendUrl,
    String? backendToken,
    required this.servicesRepository,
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

  final String backendUrl;
  final String backendToken;
  final SqliteServicesRepository servicesRepository;
  final SqliteNotificationRepository? notificationRepository;
  final AgriculturalEventProcessor _eventProcessor;
  final Duration timeout;

  DateTime? _lastDailyCheckUtc;

  Future<SchemeFetchResult> fetchAndSyncSchemes({
    String? state,
    String? ownerId,
  }) async {
    final List<GovernmentScheme> existing = await servicesRepository.listSchemes();
    final Map<String, GovernmentScheme> byCode = <String, GovernmentScheme>{
      for (final GovernmentScheme s in existing) s.schemeCode: s,
    };

    final HttpClient client = HttpClient()..connectionTimeout = timeout;
    try {
      final Map<String, String> qp = <String, String>{};
      if (state != null && state.trim().isNotEmpty) {
        qp['state'] = state.trim();
      }
      final Uri uri = Uri.parse('$backendUrl/integrations/schemes')
          .replace(queryParameters: qp.isEmpty ? null : qp);
      final HttpClientRequest req = await client.getUrl(uri).timeout(timeout);
      req.headers.set('Authorization', 'Bearer $backendToken');
      final HttpClientResponse resp = await req.close().timeout(timeout);
      final String body = await resp.transform(utf8.decoder).join().timeout(timeout);

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final Map<String, dynamic> data =
            jsonDecode(body) as Map<String, dynamic>;
        final List<dynamic> rawSchemes =
            (data['schemes'] as List<dynamic>?) ?? const <dynamic>[];
        final DateTime now = DateTime.now().toUtc();
        final List<GovernmentScheme> synced = <GovernmentScheme>[];
        int newlyDetected = 0;

        for (final dynamic item in rawSchemes) {
          if (item is! Map<String, dynamic>) continue;
          final String code = (item['scheme_code'] as String?) ?? '';
          if (code.isEmpty) continue;
          final GovernmentScheme? prev = byCode[code];
          final String? newBenefit = item['benefit_summary'] as String?;
          final String? newElig = item['eligibility_criteria'] as String?;
          final bool changed = prev == null ||
              prev.benefitSummary != newBenefit ||
              prev.eligibilityCriteria != newElig;
          if (changed) newlyDetected++;

          final GovernmentScheme scheme = GovernmentScheme(
            id: prev?.id,
            schemeCode: code,
            title: (item['title'] as String?) ?? code,
            department: item['department'] as String?,
            centralOrState: (item['central_or_state'] as String?) ?? 'central',
            applicableStates: item['applicable_states'] as String?,
            summary: (item['summary'] as String?) ?? '',
            eligibilityCriteria: newElig,
            benefitSummary: newBenefit,
            requiredDocuments: item['required_documents'] as String?,
            applicationProcess: item['application_process'] as String?,
            applicationStartDate: item['application_start_date'] as String?,
            applicationDeadline: item['application_deadline'] as String?,
            officialApplicationUrl: item['official_application_url'] as String?,
            sourceUrl: item['source_url'] as String?,
            publicationDate: item['publication_date'] as String?,
            lastVerifiedDate: item['last_verified_date'] as String?,
            stateScope: (item['central_or_state'] as String?) ?? 'central',
            fetchedAt: now,
          );
          synced.add(scheme);

          if (ownerId != null &&
              ownerId.isNotEmpty &&
              notificationRepository != null &&
              prev != null &&
              changed) {
            final AgriculturalEvent ev = AgriculturalEvent(
              type: AgriculturalEventType.schemeDeadlineApproaching,
              ownerId: ownerId,
              dedupKey: 'scheme_update_${ownerId}_${code}_${scheme.lastVerifiedDate ?? ''}',
            );
            if (_eventProcessor.markProcessedIfNew(ev)) {
              await notificationRepository!.createNotification(
                NotificationRecord(
                  ownerId: ownerId,
                  userId: ownerId,
                  title: 'Scheme Update: ${scheme.title}',
                  body:
                      'Updated eligibility or benefit details verified. Review official guidelines before applying.',
                  category: 'scheme_alert',
                ),
              );
            }
          }
        }

        if (synced.isNotEmpty) {
          await servicesRepository.upsertSchemes(synced);
        }

        final List<Map<String, String>> pibUpdates =
            ((data['pib_updates'] as List<dynamic>?) ?? const <dynamic>[])
                .whereType<Map<String, dynamic>>()
                .map(
                  (Map<String, dynamic> p) => <String, String>{
                    'title': (p['title'] ?? '').toString(),
                    'source_url': (p['source_url'] ?? '').toString(),
                    'publication_date': (p['publication_date'] ?? '').toString(),
                    'summary': (p['summary'] ?? '').toString(),
                  },
                )
                .toList();

        _lastDailyCheckUtc = now;
        final List<GovernmentScheme> merged = await servicesRepository.listSchemes();
        return SchemeFetchResult(
          success: true,
          schemes: merged,
          pibUpdates: pibUpdates,
          pibLive: data['pib_live'] == true,
          newlyVerifiedCount: newlyDetected,
          message: data['api_limitations'] as String?,
        );
      }
    } catch (e) {
      return SchemeFetchResult(
        success: false,
        schemes: existing,
        message: 'Offline or scheme service unreachable ($e). Showing cached references.',
      );
    } finally {
      client.close(force: true);
    }

    return SchemeFetchResult(
      success: false,
      schemes: existing,
      message: 'Showing locally cached government schemes.',
    );
  }

  /// Runs at most once per 24 hours unless [force] is true.
  Future<SchemeFetchResult?> runDailyCheckIfDue({
    required String ownerId,
    String? state,
    bool force = false,
  }) async {
    final DateTime now = DateTime.now().toUtc();
    if (!force &&
        _lastDailyCheckUtc != null &&
        now.difference(_lastDailyCheckUtc!).inHours < 24) {
      return null;
    }
    return fetchAndSyncSchemes(state: state, ownerId: ownerId);
  }

  /// Compares a scheme against the farmer's authorized profile without ever
  /// guaranteeing approval.
  SchemeEligibilityStatus evaluateEligibility({
    required GovernmentScheme scheme,
    UserModel? user,
    FarmerProfile? farmerProfile,
    List<Farm> farms = const <Farm>[],
  }) {
    final String? farmerState = (farms.isNotEmpty ? farms.first.state : null) ??
        user?.state;

    if (scheme.centralOrState == 'state' &&
        scheme.applicableStates != null &&
        scheme.applicableStates!.trim().isNotEmpty) {
      if (farmerState == null || farmerState.trim().isEmpty) {
        return SchemeEligibilityStatus.insufficientInformation;
      }
      if (!scheme.applicableStates!
          .toLowerCase()
          .contains(farmerState.trim().toLowerCase())) {
        return SchemeEligibilityStatus.potentiallyNotEligible;
      }
    }

    if (farms.isEmpty && farmerProfile == null) {
      return SchemeEligibilityStatus.insufficientInformation;
    }

    if (scheme.schemeCode == 'PM-KISAN' || scheme.schemeCode == 'MAHADBT-AGRI') {
      return SchemeEligibilityStatus.potentiallyEligible;
    }

    return SchemeEligibilityStatus.requiresOfficialVerification;
  }
}
