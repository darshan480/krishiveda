import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/ml_prediction_models.dart';
import '../preprocessing/image_preprocessor.dart';

/// Offline TensorFlow Lite crop disease classification service.
class DiseaseTfliteService {
  static const String modelAssetPath =
      'assets/models/disease/plant_disease_model.tflite';
  static const String labelsAssetPath = 'assets/models/disease/labels.txt';
  static const String metadataAssetPath =
      'assets/models/disease/metadata.json';

  static const double defaultConfidenceThreshold = 0.55;
  static const double defaultUncertainThreshold = 0.40;

  Interpreter? _interpreter;
  List<String> _labels = <String>[];
  List<String> _supportedCrops = <String>[];
  String _modelVersion = '1.0.0-apache2-plantvillage';
  bool _initialized = false;

  bool get isInitialized => _initialized;
  List<String> get labels => List<String>.unmodifiable(_labels);
  List<String> get supportedCrops => List<String>.unmodifiable(_supportedCrops);
  String get modelVersion => _modelVersion;

  Future<void> initialize() async {
    if (_initialized) return;

    final String rawLabels = await rootBundle.loadString(labelsAssetPath);
    _labels = rawLabels
        .split('\n')
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toList();

    final String rawMeta = await rootBundle.loadString(metadataAssetPath);
    final Map<String, dynamic> meta =
        jsonDecode(rawMeta) as Map<String, dynamic>;
    _modelVersion = (meta['model_version'] as String?) ?? _modelVersion;
    _supportedCrops = ((meta['supported_crops'] as List<dynamic>?) ??
            const <dynamic>[])
        .map((dynamic e) => e.toString())
        .toList();

    _interpreter = await Interpreter.fromAsset(modelAssetPath);
    _initialized = true;
  }

  /// Runs offline TFLite inference on a local image file without blocking UI.
  Future<DiseasePredictionResult> classifyImageFile(String filePath) async {
    try {
      final File file = File(filePath);
      if (!await file.exists()) {
        return DiseasePredictionResult(
          success: false,
          modelVersion: _modelVersion,
          predictions: const <DiseasePredictionClass>[],
          supportedCrops: _supportedCrops,
          latencyMs: 0,
          errorMessage: 'Selected image file does not exist.',
        );
      }
      final Uint8List bytes = await file.readAsBytes();
      return classifyImageBytes(bytes);
    } catch (error) {
      return DiseasePredictionResult(
        success: false,
        modelVersion: _modelVersion,
        predictions: const <DiseasePredictionClass>[],
        supportedCrops: _supportedCrops,
        latencyMs: 0,
        errorMessage: error.toString(),
      );
    }
  }

  /// Runs offline TFLite inference on raw encoded image bytes.
  Future<DiseasePredictionResult> classifyImageBytes(Uint8List bytes) async {
    try {
      await initialize();
      final Stopwatch sw = Stopwatch()..start();
      final Float32List inputFlat =
          await DiseaseImagePreprocessor.preprocessAsync(bytes);

      final Object inputTensor = inputFlat.reshape(<int>[
        1,
        DiseaseImagePreprocessor.inputHeight,
        DiseaseImagePreprocessor.inputWidth,
        DiseaseImagePreprocessor.channels,
      ]);
      final List<List<double>> output = <List<double>>[
        List<double>.filled(_labels.length, 0.0),
      ];

      _interpreter!.run(inputTensor, output);
      sw.stop();

      return buildResultFromProbabilities(
        probabilities: output.first,
        labels: _labels,
        supportedCrops: _supportedCrops,
        modelVersion: _modelVersion,
        latencyMs: sw.elapsedMilliseconds,
      );
    } catch (error) {
      return DiseasePredictionResult(
        success: false,
        modelVersion: _modelVersion,
        predictions: const <DiseasePredictionClass>[],
        supportedCrops: _supportedCrops,
        latencyMs: 0,
        errorMessage: error.toString(),
      );
    }
  }

  /// Pure output parser (also unit-tested directly on desktop without JNI).
  static DiseasePredictionResult buildResultFromProbabilities({
    required List<double> probabilities,
    required List<String> labels,
    required List<String> supportedCrops,
    String modelVersion = '1.0.0-apache2-plantvillage',
    int latencyMs = 0,
    int topK = 3,
  }) {
    if (probabilities.isEmpty || labels.isEmpty) {
      return DiseasePredictionResult(
        success: false,
        modelVersion: modelVersion,
        predictions: const <DiseasePredictionClass>[],
        supportedCrops: supportedCrops,
        latencyMs: latencyMs,
        errorMessage: 'Model probabilities or labels are empty.',
      );
    }

    final int count =
        probabilities.length < labels.length ? probabilities.length : labels.length;
    final List<DiseasePredictionClass> ranked = <DiseasePredictionClass>[];
    for (int i = 0; i < count; i++) {
      ranked.add(parseLabel(labels[i], probabilities[i]));
    }
    ranked.sort(
      (DiseasePredictionClass a, DiseasePredictionClass b) =>
          b.confidence.compareTo(a.confidence),
    );

    final List<DiseasePredictionClass> top = ranked.take(topK).toList();
    final double topConf = top.first.confidence;
    return DiseasePredictionResult(
      success: true,
      modelVersion: modelVersion,
      predictions: top,
      supportedCrops: supportedCrops,
      latencyMs: latencyMs,
      isLowConfidence: topConf < defaultConfidenceThreshold,
      isUncertain: topConf < defaultUncertainThreshold,
    );
  }

  static DiseasePredictionClass parseLabel(String rawLabel, double confidence) {
    final String clean = rawLabel.trim();
    final List<String> parts = clean.split(RegExp(r'\s+'));
    final String crop = parts.isNotEmpty
        ? parts.first[0].toUpperCase() + parts.first.substring(1)
        : 'Unknown';
    final String condition = parts.length > 1
        ? parts.skip(1).join(' ')
        : clean;
    final bool isHealthy = clean.toLowerCase().endsWith('healthy');
    return DiseasePredictionClass(
      rawLabel: clean,
      cropName: crop,
      conditionName: condition,
      confidence: confidence.clamp(0.0, 1.0),
      isHealthy: isHealthy,
    );
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _initialized = false;
  }
}
