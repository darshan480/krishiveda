/// Method used to produce an agricultural prediction or recommendation.
enum PredictionMethod {
  trainedMlModel('trained_ml_model'),
  ruleBasedAssessment('rule_based_assessment'),
  mathematicalCalculation('mathematical_calculation'),
  hybridAssessment('hybrid_assessment');

  const PredictionMethod(this.id);
  final String id;
}

/// Single ranked disease class from the local TFLite classifier.
class DiseasePredictionClass {
  const DiseasePredictionClass({
    required this.rawLabel,
    required this.cropName,
    required this.conditionName,
    required this.confidence,
    required this.isHealthy,
  });

  final String rawLabel;
  final String cropName;
  final String conditionName;
  final double confidence;
  final bool isHealthy;
}

/// Result of offline image-based crop disease classification.
class DiseasePredictionResult {
  const DiseasePredictionResult({
    required this.success,
    required this.modelVersion,
    required this.predictions,
    required this.supportedCrops,
    required this.latencyMs,
    this.isLowConfidence = false,
    this.isUncertain = false,
    this.method = PredictionMethod.trainedMlModel,
    this.safetyDisclaimer =
        'Decision support only — not a guaranteed diagnosis. Verify with an agricultural expert before applying chemical treatments.',
    this.errorMessage,
  });

  final bool success;
  final String modelVersion;
  final List<DiseasePredictionClass> predictions;
  final List<String> supportedCrops;
  final int latencyMs;
  final bool isLowConfidence;
  final bool isUncertain;
  final PredictionMethod method;
  final String safetyDisclaimer;
  final String? errorMessage;

  DiseasePredictionClass? get topPrediction =>
      predictions.isEmpty ? null : predictions.first;
}

/// Single crop candidate with Random Forest probability score.
class CropRecommendationCandidate {
  const CropRecommendationCandidate({
    required this.cropName,
    required this.score,
  });

  final String cropName;
  final double score;
}

/// Result of tabular crop recommendation (ML Random Forest or rule fallback).
class CropRecommendationResult {
  const CropRecommendationResult({
    required this.success,
    required this.method,
    required this.modelVersion,
    required this.candidates,
    this.missingInputs = const <String>[],
    this.disclaimer =
        'Recommendations depend on accurate soil and climate inputs; verify local seasonal suitability.',
    this.errorMessage,
  });

  final bool success;
  final PredictionMethod method;
  final String modelVersion;
  final List<CropRecommendationCandidate> candidates;
  final List<String> missingInputs;
  final String disclaimer;
  final String? errorMessage;
}

/// Combined output from [PersonalizedPredictionEngine].
class PersonalizedPredictionReport {
  const PersonalizedPredictionReport({
    required this.method,
    required this.summary,
    this.diseaseResult,
    this.cropResult,
    this.missingDataFields = const <String>[],
    this.safeNextSteps = const <String>[],
  });

  final PredictionMethod method;
  final String summary;
  final DiseasePredictionResult? diseaseResult;
  final CropRecommendationResult? cropResult;
  final List<String> missingDataFields;
  final List<String> safeNextSteps;
}
