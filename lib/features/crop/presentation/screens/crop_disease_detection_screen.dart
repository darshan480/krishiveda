import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/ml/inference/disease_tflite_service.dart';
import '../../../../core/ml/models/ml_prediction_models.dart';
import '../../../../data/models/crop_model.dart';
import '../../../ai_companion/presentation/orchestrator_controller.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Offline TFLite Crop Disease Detection screen integrated with local Crop
/// Disease History and the Multi-Agent Orchestrator workflow.
class CropDiseaseDetectionScreen extends StatefulWidget {
  const CropDiseaseDetectionScreen({
    super.key,
    required this.dashboardController,
    this.orchestratorController,
    this.diseaseService,
  });

  final DashboardController dashboardController;
  final OrchestratorController? orchestratorController;
  final DiseaseTfliteService? diseaseService;

  @override
  State<CropDiseaseDetectionScreen> createState() =>
      _CropDiseaseDetectionScreenState();
}

class _CropDiseaseDetectionScreenState
    extends State<CropDiseaseDetectionScreen> {
  late final DiseaseTfliteService _service;
  final ImagePicker _picker = ImagePicker();

  String? _selectedImagePath;
  String? _selectedCropId;
  bool _analyzing = false;
  bool _savingHistory = false;
  DiseasePredictionResult? _result;

  @override
  void initState() {
    super.initState();
    _service = widget.diseaseService ?? DiseaseTfliteService();
    final List<CropRecord> crops = widget.dashboardController.state.activeCrops;
    if (crops.isNotEmpty) {
      _selectedCropId = crops.first.id;
    }
  }

  @override
  void dispose() {
    if (widget.diseaseService == null) {
      _service.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;
      setState(() {
        _selectedImagePath = file.path;
        _result = null;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not access image: $error')),
      );
    }
  }

  Future<void> _analyze() async {
    if (_selectedImagePath == null || _analyzing) return;
    setState(() => _analyzing = true);
    final DiseasePredictionResult res =
        await _service.classifyImageFile(_selectedImagePath!);
    if (!mounted) return;
    setState(() {
      _result = res;
      _analyzing = false;
    });
  }

  Future<void> _saveToCropHistory() async {
    final DiseasePredictionResult? res = _result;
    final DiseasePredictionClass? top = res?.topPrediction;
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (res == null || !res.success || top == null || uid == null) return;
    if (_selectedCropId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select a crop record first to save to disease history.'),
        ),
      );
      return;
    }

    setState(() => _savingHistory = true);
    final bool ok = await widget.dashboardController.addDiseaseRecord(
      CropDiseaseRecord(
        ownerId: uid,
        cropRecordId: _selectedCropId!,
        diseaseName: '${top.cropName}: ${top.conditionName}',
        severity: top.isHealthy ? 'low' : (res.isLowConfidence ? 'low' : 'moderate'),
        confidenceScore: top.confidence,
        detectionSource: 'tflite_local:${res.modelVersion}',
        diagnosisStatus: 'ml_screening_unverified',
        photoPath: _selectedImagePath,
        symptoms:
            'Local TFLite screening (${(top.confidence * 100).toStringAsFixed(1)}% confidence). Requires expert/farmer verification.',
      ),
    );
    if (!mounted) return;
    setState(() => _savingHistory = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Saved ML screening to Crop Disease History (marked unverified).'
              : 'Unable to save disease record.',
        ),
      ),
    );
  }

  Future<void> _askOrchestrator() async {
    final OrchestratorController? ctrl = widget.orchestratorController;
    final DiseasePredictionResult? res = _result;
    if (ctrl == null || res == null || !res.success) return;

    await ctrl.submitDiseaseWorkflow(
      requestText:
          'Analyze this crop disease prediction (${res.topPrediction?.rawLabel ?? ''}) and propose follow-up inspection tasks.',
      diseasePrediction: res,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Sent ML result to Crop Intelligence, Weather & Operations agents. Review pending approval in KRISHI AI or below.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final List<CropRecord> crops = widget.dashboardController.state.activeCrops;
    final OrchestratorController? ctrl = widget.orchestratorController;

    return Scaffold(
      appBar: AppBar(title: const Text('Crop Disease Detection (Offline ML)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'On-Device PlantVillage TFLite Screening',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Works 100% offline. Supported crops: Tomato, Potato, Maize (Corn), Apple, Grape, Pepper, Soybean, and more (38 classes). Decision support only — not an expert diagnosis.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (crops.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: _selectedCropId,
              decoration: const InputDecoration(
                labelText: 'Associated Active Crop',
                prefixIcon: Icon(Icons.grass_rounded),
              ),
              items: crops
                  .map(
                    (CropRecord c) => DropdownMenuItem<String>(
                      value: c.id,
                      child: Text('${c.cropName} (${c.growthStage})'),
                    ),
                  )
                  .toList(),
              onChanged: (String? v) => setState(() => _selectedCropId = v),
            ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_selectedImagePath != null) ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(
                File(_selectedImagePath!),
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _analyzing ? null : _analyze,
              icon: const Icon(Icons.biotech_rounded),
              label: Text(_analyzing ? 'Analyzing Locally...' : 'Analyze Leaf Photo'),
            ),
          ],
          if (_result != null) ...<Widget>[
            const SizedBox(height: 16),
            Card(
              color: _result!.success
                  ? (_result!.isUncertain || _result!.isLowConfidence
                      ? colorScheme.tertiaryContainer
                      : colorScheme.primaryContainer)
                  : colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: !_result!.success
                    ? Text(_result!.errorMessage ?? 'Analysis failed.')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _result!.isUncertain
                                ? 'Uncertain / Unsupported Image'
                                : 'Top Prediction: ${_result!.topPrediction!.cropName} — ${_result!.topPrediction!.conditionName}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Confidence: ${(_result!.topPrediction!.confidence * 100).toStringAsFixed(1)}% • '
                            'Latency: ${_result!.latencyMs} ms • Model: ${_result!.modelVersion}',
                          ),
                          if (_result!.isUncertain) ...<Widget>[
                            const SizedBox(height: 8),
                            const Text(
                              'UNSUPPORTED OR UNCLEAR IMAGE: Confidence is too low for a reliable diagnosis. Please capture a clear, close-up leaf photo of a supported crop.',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ] else if (_result!.isLowConfidence) ...<Widget>[
                            const SizedBox(height: 8),
                            const Text(
                              'LOW CONFIDENCE WARNING: Retake a clearer, well-lit close-up photo of a single leaf against a plain background.',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                          const Divider(height: 20),
                          const Text(
                            'Top Candidates:',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          ..._result!.predictions.map(
                            (DiseasePredictionClass p) => Text(
                              '• ${p.cropName} — ${p.conditionName} (${(p.confidence * 100).toStringAsFixed(1)}%)',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _result!.safetyDisclaimer,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              FilledButton.tonalIcon(
                                onPressed: _savingHistory || _result!.isUncertain
                                    ? null
                                    : _saveToCropHistory,
                                icon: const Icon(Icons.save_outlined),
                                label: const Text('Save to History'),
                              ),
                              if (ctrl != null)
                                FilledButton.icon(
                                  onPressed:
                                      ctrl.isProcessing ? null : _askOrchestrator,
                                  icon: const Icon(Icons.psychology_outlined),
                                  label: const Text('Ask Crop & Ops Agents'),
                                ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
