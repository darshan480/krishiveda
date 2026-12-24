import 'dart:convert';
import 'dart:io';

import '../../agents/contracts/agent_contexts.dart';
import '../../agents/specialized/weather_water_agent.dart';
import '../../data/models/supporting_models.dart';
import '../../data/repositories/sqlite_weather_cache_repository.dart';
import '../utils/uuid_generator.dart';

/// Live + cached Open-Meteo weather provider (free, no API key required) using
/// explicit farm coordinates and SQLite `weather_cache` fallback.
class OpenMeteoWeatherProvider implements WeatherDataProvider {
  OpenMeteoWeatherProvider({
    required this.cacheRepository,
    this.cacheTtl = const Duration(hours: 2),
    this.requestTimeout = const Duration(seconds: 8),
  });

  final SqliteWeatherCacheRepository cacheRepository;
  final Duration cacheTtl;
  final Duration requestTimeout;

  @override
  Future<WeatherContext?> fetchLatest({
    required String locationKey,
    double? latitude,
    double? longitude,
    String? ownerId,
    String? farmId,
  }) async {
    if (latitude != null && longitude != null) {
      try {
        final WeatherCache? live = await _fetchFromOpenMeteo(
          locationKey: locationKey,
          latitude: latitude,
          longitude: longitude,
          ownerId: ownerId ?? 'local',
          farmId: farmId,
        );
        if (live != null) {
          if (ownerId != null) {
            await cacheRepository.saveCache(live);
          }
          return WeatherContext(
            locationKey: live.locationKey,
            temperatureC: live.temperatureC,
            humidityPct: live.humidityPct,
            rainfallMm: live.rainfallMm,
            fetchedAtUtc: live.fetchedAt,
            isStale: false,
          );
        }
      } catch (_) {
        // Fall back cleanly to SQLite cache below when offline or timed out.
      }
    }

    if (ownerId != null) {
      final WeatherCache? cached = await cacheRepository.getLatestForFarm(
        ownerId: ownerId,
        farmId: farmId,
      );
      if (cached != null) {
        return WeatherContext(
          locationKey: cached.locationKey,
          temperatureC: cached.temperatureC,
          humidityPct: cached.humidityPct,
          rainfallMm: cached.rainfallMm,
          fetchedAtUtc: cached.fetchedAt,
          isStale: cached.isStaleAt(DateTime.now().toUtc()),
          isDemoData: cached.isDemoData,
        );
      }
    }
    return null;
  }

  Future<WeatherCache?> _fetchFromOpenMeteo({
    required String locationKey,
    required double latitude,
    required double longitude,
    required String ownerId,
    String? farmId,
  }) async {
    final Uri uri = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      <String, String>{
        'latitude': latitude.toStringAsFixed(4),
        'longitude': longitude.toStringAsFixed(4),
        'current':
            'temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m,weather_code',
        'daily':
            'temperature_2m_max,temperature_2m_min,precipitation_probability_max',
        'forecast_days': '3',
        'timezone': 'auto',
      },
    );

    final HttpClient client = HttpClient()..connectionTimeout = requestTimeout;
    try {
      final HttpClientRequest req = await client.getUrl(uri).timeout(requestTimeout);
      final HttpClientResponse res = await req.close().timeout(requestTimeout);
      if (res.statusCode != 200) {
        return null;
      }
      final String body = await res.transform(utf8.decoder).join();
      return parseOpenMeteoResponse(
        jsonBody: body,
        locationKey: locationKey,
        ownerId: ownerId,
        farmId: farmId,
        cacheTtl: cacheTtl,
      );
    } finally {
      client.close(force: true);
    }
  }

  /// Pure parser for Open-Meteo JSON responses (also unit-tested directly).
  static WeatherCache parseOpenMeteoResponse({
    required String jsonBody,
    required String locationKey,
    required String ownerId,
    String? farmId,
    Duration cacheTtl = const Duration(hours: 2),
  }) {
    final Map<String, dynamic> data =
        jsonDecode(jsonBody) as Map<String, dynamic>;
    final Map<String, dynamic> current =
        (data['current'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final DateTime now = DateTime.now().toUtc();

    return WeatherCache(
      id: UuidGenerator.v4(),
      farmId: farmId,
      locationKey: locationKey,
      temperatureC: (current['temperature_2m'] as num?)?.toDouble(),
      humidityPct: (current['relative_humidity_2m'] as num?)?.toDouble(),
      rainfallMm: (current['precipitation'] as num?)?.toDouble(),
      forecastJson: jsonBody,
      fetchedAt: now,
      expiresAt: now.add(cacheTtl),
      isDemoData: false,
      ownerId: ownerId,
    );
  }
}
