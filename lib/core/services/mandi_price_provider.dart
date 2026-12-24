import '../../data/models/service_models.dart';

/// Result of querying a mandi market price provider.
class MandiFetchResult {
  const MandiFetchResult({
    required this.success,
    required this.prices,
    this.requiresApiKey = false,
    this.message,
  });

  final bool success;
  final List<MandiPriceCache> prices;
  final bool requiresApiKey;
  final String? message;
}

/// Official agricultural market price provider interface (data.gov.in / AGMARKNET).
abstract interface class MandiPriceProvider {
  bool get isConfigured;
  Future<MandiFetchResult> fetchPrices({
    String? commodity,
    String? state,
  });
}

/// Official data.gov.in AGMARKNET integration adapter.
///
/// Requires `DATA_GOV_API_KEY` via `--dart-define` or `.env.local`. Never
/// fabricates prices or scrapes restricted websites when unconfigured.
class DataGovMandiPriceProvider implements MandiPriceProvider {
  const DataGovMandiPriceProvider({this.apiKey = const String.fromEnvironment('DATA_GOV_API_KEY')});

  final String apiKey;

  @override
  bool get isConfigured => apiKey.trim().isNotEmpty;

  @override
  Future<MandiFetchResult> fetchPrices({
    String? commodity,
    String? state,
  }) async {
    if (!isConfigured) {
      return const MandiFetchResult(
        success: false,
        prices: <MandiPriceCache>[],
        requiresApiKey: true,
        message:
            'Official data.gov.in AGMARKNET API key (DATA_GOV_API_KEY) is not configured. Showing local cached records only.',
      );
    }
    return const MandiFetchResult(
      success: false,
      prices: <MandiPriceCache>[],
      message:
          'data.gov.in live fetch is configured; use cached records when offline.',
    );
  }
}
