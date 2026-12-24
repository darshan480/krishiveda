import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/ml_prediction_models.dart';

/// Offline Random Forest inference service reading the exported Python
/// `rf_model.json` decision trees with zero server dependency.
class CropRfInferenceService {
  static const String modelAssetPath =
      'assets/models/crop_recommendation/rf_model.json';

  Map<String, dynamic>? _model;

  bool get isLoaded => _model != null;

  Future<void> initialize() async {
    if (_model != null) return;
    final String raw = await rootBundle.loadString(modelAssetPath);
    _model = jsonDecode(raw) as Map<String, dynamic>;
  }

  void loadFromJsonString(String jsonStr) {
    _model = jsonDecode(jsonStr) as Map<String, dynamic>;
  }

  /// Evaluates the 7-feature vector `[N, P, K, temperature, humidity, ph, rainfall]`.
  /// Never invents missing measurements; returns explicit missing-input errors.
  CropRecommendationResult predict({
    required double? nitrogenKgHa,
    required double? phosphorusKgHa,
    required double? potassiumKgHa,
    required double? temperatureC,
    required double? humidityPct,
    required double? ph,
    required double? rainfallMm,
    int topK = 3,
  }) {
    final List<String> missing = <String>[
      if (nitrogenKgHa == null) 'nitrogen_kg_ha',
      if (phosphorusKgHa == null) 'phosphorus_kg_ha',
      if (potassiumKgHa == null) 'potassium_kg_ha',
      if (temperatureC == null) 'temperature_c',
      if (humidityPct == null) 'humidity_pct',
      if (ph == null) 'soil_ph',
      if (rainfallMm == null) 'rainfall_mm',
    ];
    if (missing.isNotEmpty) {
      return CropRecommendationResult(
        success: false,
        method: PredictionMethod.ruleBasedAssessment,
        modelVersion: 'missing_inputs',
        candidates: const <CropRecommendationCandidate>[],
        missingInputs: missing,
        errorMessage:
            'Missing required Random Forest inputs: ${missing.join(', ')}.',
      );
    }

    if (_model == null) {
      return const CropRecommendationResult(
        success: false,
        method: PredictionMethod.trainedMlModel,
        modelVersion: 'unloaded',
        candidates: <CropRecommendationCandidate>[],
        errorMessage: 'Crop Random Forest model is not loaded.',
      );
    }

    if (ph! < 0 || ph > 14) {
      return const CropRecommendationResult(
        success: false,
        method: PredictionMethod.trainedMlModel,
        modelVersion: '1.0.0',
        candidates: <CropRecommendationCandidate>[],
        errorMessage: 'Soil pH must be between 0 and 14.',
      );
    }
    if (humidityPct! < 0 || humidityPct > 100) {
      return const CropRecommendationResult(
        success: false,
        method: PredictionMethod.trainedMlModel,
        modelVersion: '1.0.0',
        candidates: <CropRecommendationCandidate>[],
        errorMessage: 'Humidity must be between 0% and 100%.',
      );
    }
    if (nitrogenKgHa! < 0 ||
        phosphorusKgHa! < 0 ||
        potassiumKgHa! < 0 ||
        rainfallMm! < 0) {
      return const CropRecommendationResult(
        success: false,
        method: PredictionMethod.trainedMlModel,
        modelVersion: '1.0.0',
        candidates: <CropRecommendationCandidate>[],
        errorMessage: 'NPK and rainfall values cannot be negative.',
      );
    }

    final List<double> features = <double>[
      nitrogenKgHa,
      phosphorusKgHa,
      potassiumKgHa,
      temperatureC!,
      humidityPct,
      ph,
      rainfallMm,
    ];

    final List<String> classes = (_model!['classes'] as List<dynamic>)
        .map((dynamic e) => e.toString())
        .toList();
    final List<dynamic> trees = _model!['trees'] as List<dynamic>;
    final String version = (_model!['model_version'] as String?) ?? '1.0.0';

    final List<double> avgProbs = List<double>.filled(classes.length, 0.0);
    for (final dynamic rawTree in trees) {
      Map<String, dynamic> node = rawTree as Map<String, dynamic>;
      while (node['leaf'] != true) {
        final int fIdx = node['f'] as int;
        final double thresh = (node['t'] as num).toDouble();
        node = (features[fIdx] <= thresh ? node['l'] : node['r'])
            as Map<String, dynamic>;
      }
      final List<dynamic> probs = node['probs'] as List<dynamic>;
      for (int i = 0; i < classes.length && i < probs.length; i++) {
        avgProbs[i] += (probs[i] as num).toDouble();
      }
    }

    for (int i = 0; i < avgProbs.length; i++) {
      avgProbs[i] /= trees.length;
    }

    final List<CropRecommendationCandidate> candidates =
        <CropRecommendationCandidate>[];
    for (int i = 0; i < classes.length; i++) {
      candidates.add(
        CropRecommendationCandidate(
          cropName: classes[i],
          score: avgProbs[i],
        ),
      );
    }
    candidates.sort(
      (CropRecommendationCandidate a, CropRecommendationCandidate b) =>
          b.score.compareTo(a.score),
    );

    return CropRecommendationResult(
      success: true,
      method: PredictionMethod.trainedMlModel,
      modelVersion: version,
      candidates: candidates.take(topK).toList(),
    );
  }
}
