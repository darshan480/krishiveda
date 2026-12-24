import '../../core/ml/models/ml_prediction_models.dart';
import '../base/agent_interface.dart';
import '../contracts/agent_contexts.dart';
import '../knowledge/agricultural_rules.dart';
import '../services/farm_context_service.dart';
import 'specialized_agent_base.dart';

/// Agent 1: Crop Intelligence Agent (rule-based, offline-capable).
class CropIntelligenceAgent extends SpecializedKrishivedaAgent {
  @override
  String get agentId => 'crop_intelligence';
  @override
  String get agentName => 'Crop Intelligence Agent';
  @override
  AgentDomain get domain => AgentDomain.cropIntelligence;
  @override
  bool get supportsOfflineExecution => true;

  @override
  List<String> get supportedIntents => const <String>[
        'crop_recommendation',
        'crop_rotation',
        'crop_disease_assistance',
        'harvest_planning',
      ];

  @override
  List<String> get supportedCapabilities => supportedIntents;

  @override
  List<String> get requiredContext => const <String>['farmContext', 'cropContext'];

  @override
  List<String> get availableTools =>
      const <String>['read_farm_info', 'read_crop_records'];

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    final String intent =
        (context.metadata['primaryIntent'] as String?) ?? 'crop_recommendation';
    final DigitalFarmContextBundle? bundle =
        context.metadata['contextBundle'] as DigitalFarmContextBundle?;
    final FarmContext? farm = context.farmContext;
    final CropContext? crop = context.cropContext;
    final WeatherContext? weather = context.weatherContext;

    final List<String> missing = <String>[
      if (farm == null) 'farm_profile',
      if (farm != null && farm.soilType == null) 'soil_type',
      if (farm != null && farm.soilPh == null) 'soil_ph',
    ];
    final List<String> evidence = <String>[];
    final List<String> risks = <String>[];
    final List<String> actions = <String>[];

    if (farm != null) {
      evidence.add('Farm: ${farm.farmName} (${farm.locationName})');
      if (farm.soilType != null) evidence.add('Soil: ${farm.soilType}');
      if (farm.soilPh != null) {
        evidence.add('Soil pH: ${farm.soilPh!.toStringAsFixed(1)}');
      }
      if (farm.irrigationMethod != null) {
        evidence.add('Irrigation: ${farm.irrigationMethod}');
      }
    }

    String summary;
    if (intent == 'crop_rotation') {
      final String? prevCrop = crop?.previousCropName ??
          (bundle != null && bundle.historicalCrops.isNotEmpty
              ? bundle.historicalCrops.first.cropName
              : null);
      if (prevCrop == null) {
        missing.add('previous_crop_history');
        summary =
            'No previous or historical crop records found for ${farm?.farmName ?? 'this farm'}. Record a previous crop to receive farm-specific rotation guidance instead of generic suggestions.';
      } else {
        final String? season =
            context.metadata['season'] as String?;
        final List<(String, String)> rot =
            AgriculturalKnowledgeBase.suggestRotation(
          previousCropName: prevCrop,
          targetSeason: season,
        );
        evidence.add('Previous crop: $prevCrop');
        summary =
            'Crop rotation options after $prevCrop:\n${rot.map((e) => '• ${e.$1}: ${e.$2}').join('\n')}';
      }
    } else if (context.metadata['diseasePrediction'] != null ||
        intent == 'crop_disease_assistance' ||
        intent == 'weather_risk') {
      final DiseasePredictionResult? mlDisease =
          context.metadata['diseasePrediction'] as DiseasePredictionResult?;
      if (mlDisease != null && mlDisease.success && mlDisease.topPrediction != null) {
        final DiseasePredictionClass top = mlDisease.topPrediction!;
        evidence.add(
          'Local TFLite (${mlDisease.modelVersion}): ${top.cropName} — ${top.conditionName} (${(top.confidence * 100).toStringAsFixed(1)}%)',
        );
        if (mlDisease.isLowConfidence || mlDisease.isUncertain) {
          risks.add(
            'Low-confidence ML screening (${(top.confidence * 100).toStringAsFixed(1)}%); retake a well-lit close-up leaf photo.',
          );
        } else if (!top.isHealthy) {
          risks.add(
            'ML screening flagged ${top.conditionName} on ${top.cropName}. Inspect adjacent plants and isolate severely affected leaves.',
          );
        }
        if (weather != null && !weather.isStale) {
          if ((weather.humidityPct ?? 0) >= 75 ||
              (weather.rainfallMm ?? 0) >= 10) {
            risks.add(
              'High moisture/rainfall (${weather.rainfallMm ?? 0} mm, ${weather.humidityPct ?? 0}% RH) can accelerate spread.',
            );
          }
        } else {
          missing.add('fresh_weather_data');
        }
        actions.add(
          'Schedule field inspection and expert confirmation for ${crop?.cropName ?? top.cropName}.',
        );
        summary =
            'Hybrid ML + Agronomic Assessment (${top.cropName} — ${top.conditionName}, ${(top.confidence * 100).toStringAsFixed(1)}%): '
            '${top.isHealthy ? 'Leaf appears healthy in local screening; continue routine monitoring.' : 'Inspect affected plot, verify symptoms manually, and consult an agricultural expert before any chemical treatment.'} '
            '${mlDisease.safetyDisclaimer}';
      } else if (crop == null) {
        missing.add('active_crop');
        summary =
            'No active crop record found to evaluate disease risk. Add an active crop in My Crops first.';
      } else {
        evidence.add('Active crop: ${crop.cropName} (${crop.growthStage})');
        if (crop.recentDiseaseNames.isNotEmpty) {
          risks.add(
            'Farmer-reported history: ${crop.recentDiseaseNames.join(', ')}',
          );
        }
        if (weather != null && !weather.isStale) {
          if ((weather.humidityPct ?? 0) >= 75 ||
              (weather.rainfallMm ?? 0) >= 10) {
            risks.add(
              'High moisture/rainfall (${weather.rainfallMm ?? 0} mm, ${weather.humidityPct ?? 0}% RH) elevates fungal/foliar inspection priority.',
            );
          }
        } else {
          missing.add('fresh_weather_data');
        }
        actions.add(
          'Schedule a field inspection for ${crop.cropName} (${crop.growthStage}).',
        );
        summary =
            'Advisory disease risk review for ${crop.cropName} (${crop.growthStage}): '
            '${risks.isEmpty ? 'No elevated symptom or moisture risk flags recorded.' : risks.join(' ')} '
            'Note: This is a rule-based risk check, not a confirmed diagnosis. Use Crop Disease Detection for local TFLite leaf screening.';
      }
    } else if (intent == 'harvest_planning') {
      if (crop == null) {
        missing.add('active_crop');
        summary =
            'No active crop found for harvest planning. Add your crop and expected harvest date in My Crops.';
      } else {
        final DateTime? exp = crop.expectedHarvestDateUtc;
        final int growthCount = bundle?.growthRecords.length ?? 0;
        evidence.add('Growth observations recorded: $growthCount');
        if (exp == null) {
          missing.add('expected_harvest_date');
          summary =
              '${crop.cropName} (${crop.growthStage}) has no expected harvest date set. Update the crop record to plan harvest tasks.';
        } else {
          final int daysLeft = exp.difference(DateTime.now().toUtc()).inDays;
          actions.add(
            'Prepare storage, labor, and harvest logging for ${crop.cropName}.',
          );
          summary =
              'Harvest planning for ${crop.cropName} (${crop.growthStage}): expected in $daysLeft day(s). '
              '${growthCount == 0 ? 'No growth observations recorded yet—log field condition before harvest. ' : ''}'
              'Actual yield is not predicted without an evaluated yield model.';
        }
      }
    } else {
      // Crop recommendation
      if (farm == null) {
        summary =
            'Add a Farm Profile first so Crop Intelligence Agent can evaluate soil type, pH, and water availability.';
      } else {
        final List<String> matches = <String>[];
        for (final CropSuitabilityRule rule
            in AgriculturalKnowledgeBase.cropRules) {
          final bool soilOk = farm.soilType == null ||
              rule.preferredSoilTypes.any(
                (String s) =>
                    s.toLowerCase().contains(farm.soilType!.toLowerCase()) ||
                    farm.soilType!.toLowerCase().contains(s.toLowerCase()),
              );
          final bool phOk = farm.soilPh == null ||
              (farm.soilPh! >= rule.minPh && farm.soilPh! <= rule.maxPh);
          if (soilOk && phOk) {
            matches.add('${rule.cropName} (${rule.seasons.join('/')}) — ${rule.sourceReference}');
          }
        }
        summary = matches.isEmpty
            ? 'No rule-matched crops found for soil "${farm.soilType ?? 'unknown'}" and pH ${farm.soilPh?.toStringAsFixed(1) ?? 'unknown'}. Verify soil test entries.'
            : 'Rule-based crop suitability for ${farm.farmName} (${farm.soilType ?? 'soil unspecified'}, pH ${farm.soilPh?.toStringAsFixed(1) ?? 'unspecified'}):\n• ${matches.take(4).join('\n• ')}';
      }
    }

    if (bundle != null &&
        bundle.activeCrops.isNotEmpty &&
        bundle.growthRecords.isEmpty) {
      risks.add('No crop growth observations recorded yet.');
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
      missingInformation: missing.toSet().toList(),
      dataFreshness: 'Local SQLite farm & crop records (offline-ready)',
      riskIndicators: risks,
      proposedActions: actions,
      requiresUserApproval: false,
      isOfflineGenerated: context.isOffline,
      disclaimer:
          'Rule-based agronomic guidance (ICAR reference guidelines), not a trained ML model or guaranteed yield/diagnosis.',
    ).toAgentResult();
  }
}
