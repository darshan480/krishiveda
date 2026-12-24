import '../../data/models/farm_model.dart';
import '../base/agent_interface.dart';
import '../contracts/agent_contexts.dart';
import '../services/farm_context_service.dart';
import 'specialized_agent_base.dart';

/// Optional live weather provider interface for future online API integration.
abstract interface class WeatherDataProvider {
  Future<WeatherContext?> fetchLatest({
    required String locationKey,
    double? latitude,
    double? longitude,
  });
}

/// Agent 2: Weather & Water Agent (offline cache + rule-based irrigation).
class WeatherWaterAgent extends SpecializedKrishivedaAgent {
  WeatherWaterAgent({this.liveWeatherProvider});

  final WeatherDataProvider? liveWeatherProvider;

  @override
  String get agentId => 'weather_water';
  @override
  String get agentName => 'Weather & Water Agent';
  @override
  AgentDomain get domain => AgentDomain.weatherAndWater;
  @override
  bool get supportsOfflineExecution => true;

  @override
  List<String> get supportedIntents => const <String>[
        'weather_risk',
        'irrigation_planning',
      ];

  @override
  List<String> get supportedCapabilities => supportedIntents;

  @override
  List<String> get requiredContext =>
      const <String>['farmContext', 'weatherContext'];

  @override
  List<String> get availableTools => const <String>[
        'read_farm_info',
        'read_cached_weather',
        'update_farming_task',
      ];

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    final FarmContext? farm = context.farmContext;
    final WeatherContext? weather = context.weatherContext;
    final DigitalFarmContextBundle? bundle =
        context.metadata['contextBundle'] as DigitalFarmContextBundle?;

    final List<String> missing = <String>[];
    final List<String> evidence = <String>[];
    final List<String> risks = <String>[];
    final List<String> actions = <String>[];

    if (farm == null) {
      missing.add('farm_profile');
      return SpecializedAgentReport(
        agentId: agentId,
        agentName: agentName,
        domain: domain,
        supportedIntents: supportedIntents,
        supportedCapabilities: supportedCapabilities,
        requiredContext: requiredContext,
        availableTools: availableTools,
        supportsOffline: supportsOfflineExecution,
        summary:
            'No farm profile found. Add a farm and irrigation profile before evaluating irrigation.',
        evidenceSummary: evidence,
        missingInformation: missing,
        dataFreshness: 'Unavailable',
        riskIndicators: risks,
        proposedActions: actions,
        requiresUserApproval: false,
        isOfflineGenerated: context.isOffline,
      ).toAgentResult();
    }

    evidence.add('Location: ${farm.locationName}');
    if (farm.irrigationMethod != null) {
      evidence.add('Irrigation method: ${farm.irrigationMethod}');
    } else {
      missing.add('irrigation_profile');
    }
    if (farm.primaryWaterSource != null) {
      evidence.add('Water source: ${farm.primaryWaterSource}');
    } else {
      missing.add('water_sources');
    }

    final SoilProfile? soil =
        bundle != null && bundle.soilProfiles.isNotEmpty
            ? bundle.soilProfiles.first
            : null;
    if (soil?.moisturePct != null) {
      evidence.add('Measured soil moisture: ${soil!.moisturePct!.toStringAsFixed(1)}%');
    } else {
      missing.add('measured_soil_moisture');
    }

    final String freshness;
    final bool hasWeather = weather != null;
    if (!hasWeather) {
      freshness = 'No cached or live weather data available';
      missing.add('weather_data');
    } else if (weather.isStale) {
      freshness =
          'STALE cached weather (fetched ${weather.fetchedAtUtc.toIso8601String()})';
      risks.add('Weather cache is stale; verify local sky/rain conditions.');
    } else {
      freshness =
          'Cached weather (fetched ${weather.fetchedAtUtc.toIso8601String()})';
    }

    final double rainfall = weather?.rainfallMm ?? 0;
    final bool shouldPostponeForRain =
        weather != null && !weather.isStale && rainfall >= 10.0;
    final bool highSoilMoisture = (soil?.moisturePct ?? 0) >= 65.0;

    bool requiresApproval = false;
    String summary;
    if (shouldPostponeForRain) {
      requiresApproval = true;
      risks.add('Rainfall (${rainfall.toStringAsFixed(1)} mm) recorded.');
      actions.add(
        'Propose postponing irrigation on ${farm.farmName} (requires user approval before modifying scheduled tasks).',
      );
      summary =
          'Postpone irrigation on ${farm.farmName}: ${rainfall.toStringAsFixed(1)} mm rainfall in weather data. '
          'Conservation tip: capture runoff into farm pond/recharge pit if available.';
    } else if (highSoilMoisture) {
      summary =
          'Soil moisture is ${soil!.moisturePct!.toStringAsFixed(1)}% on ${farm.farmName}; delay irrigation to avoid waterlogging and save water.';
    } else if (!hasWeather) {
      summary =
          'Live/cached weather is unavailable for ${farm.locationName}. '
          'Based on local profile (${farm.irrigationMethod ?? 'unspecified method'}, ${farm.primaryWaterSource ?? 'unspecified source'}), check soil moisture manually before irrigating; drip irrigation is preferred for water conservation.';
    } else {
      summary =
          'No heavy rainfall flagged (${rainfall.toStringAsFixed(1)} mm, ${freshness.toLowerCase()}). '
          'Irrigate according to crop stage using ${farm.irrigationMethod ?? 'available method'} during early morning/evening to minimize evaporation.';
    }

    return SpecializedAgentReport(
      agentId: agentId,
      agentName: agentName,
      domain: domain,
      supportedIntents: supportedIntents,
      supportedCapabilities: supportedCapabilities,
      requiredContext: requiredContext,
      availableTools: availableTools,
      supportsOffline: supportsOfflineExecution,
      summary: summary,
      evidenceSummary: evidence,
      missingInformation: missing,
      dataFreshness: freshness,
      riskIndicators: risks,
      proposedActions: actions,
      requiresUserApproval: requiresApproval,
      isOfflineGenerated: context.isOffline,
      disclaimer:
          'Does not control physical irrigation valves. Weather advice relies strictly on cached/recorded data without fabricating forecasts.',
    ).toAgentResult();
  }
}
