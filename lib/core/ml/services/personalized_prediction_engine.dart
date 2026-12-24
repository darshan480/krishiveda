import '../../../agents/base/agent_interface.dart';
import '../../../agents/contracts/agent_contexts.dart';
import '../../../agents/services/farm_context_service.dart';
import '../../../agents/specialized/crop_intelligence_agent.dart';
import '../inference/crop_rf_inference_service.dart';
import '../inference/disease_tflite_service.dart';
import '../models/ml_prediction_models.dart';

/// Combines local TFLite disease classification, Random Forest crop
/// recommendation, Digital Farm Context, and rule-based Crop Intelligence.
class PersonalizedPredictionEngine {
  PersonalizedPredictionEngine({
    required this.diseaseService,
    required this.cropRfService,
    required this.cropIntelligenceAgent,
  });

  final DiseaseTfliteService diseaseService;
  final CropRfInferenceService cropRfService;
  final CropIntelligenceAgent cropIntelligenceAgent;

  /// Runs hybrid crop recommendation: uses Random Forest when all 7 features
  /// are available; otherwise falls back to [CropIntelligenceAgent] rules.
  Future<PersonalizedPredictionReport> recommendCrops({
    required DigitalFarmContextBundle contextBundle,
    double? nitrogenOverride,
    double? phosphorusOverride,
    double? potassiumOverride,
    double? phOverride,
    double? temperatureOverride,
    double? humidityOverride,
    double? rainfallOverride,
  }) async {
    final FarmContext? farm = contextBundle.agentContext.farmContext;
    final WeatherContext? weather = contextBundle.agentContext.weatherContext;

    final double? n = nitrogenOverride ?? farm?.nitrogenKgHa;
    final double? p = phosphorusOverride ?? farm?.phosphorusKgHa;
    final double? k = potassiumOverride ?? farm?.potassiumKgHa;
    final double? ph = phOverride ?? farm?.soilPh;
    final double? temp = temperatureOverride ?? weather?.temperatureC;
    final double? hum = humidityOverride ?? weather?.humidityPct;
    final double? rain = rainfallOverride ?? weather?.rainfallMm;

    if (!cropRfService.isLoaded) {
      await cropRfService.initialize();
    }

    final CropRecommendationResult rfResult = cropRfService.predict(
      nitrogenKgHa: n,
      phosphorusKgHa: p,
      potassiumKgHa: k,
      temperatureC: temp,
      humidityPct: hum,
      ph: ph,
      rainfallMm: rain,
    );

    final AgentResult ruleResult = await cropIntelligenceAgent.evaluate(
      AgentContext(
        requestId: contextBundle.agentContext.requestId,
        activeRoleIds: contextBundle.agentContext.activeRoleIds,
        isOffline: contextBundle.agentContext.isOffline,
        farmId: contextBundle.agentContext.farmId,
        farmContext: farm,
        cropContext: contextBundle.agentContext.cropContext,
        weatherContext: weather,
        metadata: <String, Object?>{
          'primaryIntent': 'crop_recommendation',
          'contextBundle': contextBundle,
        },
      ),
    );

    if (rfResult.success) {
      final String topList = rfResult.candidates
          .map(
            (CropRecommendationCandidate c) =>
                '${c.cropName} (${(c.score * 100).toStringAsFixed(1)}%)',
          )
          .join(', ');
      return PersonalizedPredictionReport(
        method: PredictionMethod.hybridAssessment,
        summary:
            'ML Random Forest top crops: $topList.\n\nAgronomic Context:\n${ruleResult.summary}',
        cropResult: rfResult,
        missingDataFields: contextBundle.missingDataFields,
        safeNextSteps: const <String>[
          'Verify seasonal sowing window and local water availability before sowing.',
        ],
      );
    }

    return PersonalizedPredictionReport(
      method: PredictionMethod.ruleBasedAssessment,
      summary:
          'Rule-based guidance (ML Random Forest requires: ${rfResult.missingInputs.join(', ')}):\n${ruleResult.summary}',
      cropResult: rfResult,
      missingDataFields: <String>{
        ...contextBundle.missingDataFields,
        ...rfResult.missingInputs,
      }.toList(),
      safeNextSteps: const <String>[
        'Record soil NPK, pH, and weather inputs for ML-scored crop recommendations.',
      ],
    );
  }
}
