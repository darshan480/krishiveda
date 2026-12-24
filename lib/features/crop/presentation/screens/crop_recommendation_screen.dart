import 'package:flutter/material.dart';

import '../../../../agents/services/farm_context_service.dart';
import '../../../../agents/specialized/crop_intelligence_agent.dart';
import '../../../../core/ml/inference/crop_rf_inference_service.dart';
import '../../../../core/ml/inference/disease_tflite_service.dart';
import '../../../../core/ml/models/ml_prediction_models.dart';
import '../../../../core/ml/services/personalized_prediction_engine.dart';
import '../../../../data/models/farm_model.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Offline Random Forest + Rule-Based Hybrid Crop Recommendation screen
/// auto-populated from Digital Farm Profile without inventing missing data.
class CropRecommendationScreen extends StatefulWidget {
  const CropRecommendationScreen({
    super.key,
    required this.dashboardController,
    required this.farmContextService,
    this.rfService,
  });

  final DashboardController dashboardController;
  final FarmContextService farmContextService;
  final CropRfInferenceService? rfService;

  @override
  State<CropRecommendationScreen> createState() =>
      _CropRecommendationScreenState();
}

class _CropRecommendationScreenState extends State<CropRecommendationScreen> {
  final TextEditingController _nCtrl = TextEditingController();
  final TextEditingController _pCtrl = TextEditingController();
  final TextEditingController _kCtrl = TextEditingController();
  final TextEditingController _phCtrl = TextEditingController();
  final TextEditingController _tempCtrl = TextEditingController();
  final TextEditingController _humCtrl = TextEditingController();
  final TextEditingController _rainCtrl = TextEditingController();

  late final CropRfInferenceService _rfService;
  bool _loading = false;
  bool _phFromFarm = false;
  bool _npkFromFarm = false;
  PersonalizedPredictionReport? _report;

  @override
  void initState() {
    super.initState();
    _rfService = widget.rfService ?? CropRfInferenceService();
    _prefillFromFarm();
  }

  void _prefillFromFarm() {
    final DashboardState state = widget.dashboardController.state;
    final String? farmId = state.selectedFarmId ??
        (state.activeFarms.isNotEmpty ? state.activeFarms.first.id : null);
    if (farmId == null) return;

    final List<SoilProfile> soils = state.soilForFarm(farmId);
    if (soils.isNotEmpty) {
      final SoilProfile s = soils.first;
      if (s.ph != null) {
        _phCtrl.text = s.ph!.toStringAsFixed(1);
        _phFromFarm = true;
      }
      if (s.nitrogenKgHa != null) {
        _nCtrl.text = s.nitrogenKgHa!.toStringAsFixed(1);
        _npkFromFarm = true;
      }
      if (s.phosphorusKgHa != null) {
        _pCtrl.text = s.phosphorusKgHa!.toStringAsFixed(1);
      }
      if (s.potassiumKgHa != null) {
        _kCtrl.text = s.potassiumKgHa!.toStringAsFixed(1);
      }
      if (s.moisturePct != null) {
        _humCtrl.text = s.moisturePct!.toStringAsFixed(1);
      }
    }
  }

  @override
  void dispose() {
    _nCtrl.dispose();
    _pCtrl.dispose();
    _kCtrl.dispose();
    _phCtrl.dispose();
    _tempCtrl.dispose();
    _humCtrl.dispose();
    _rainCtrl.dispose();
    super.dispose();
  }

  double? _tryParse(TextEditingController c) =>
      c.text.trim().isEmpty ? null : double.tryParse(c.text.trim());

  Future<void> _runRecommendation() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;

    setState(() => _loading = true);
    final DigitalFarmContextBundle bundle =
        await widget.farmContextService.buildContext(
      userId: uid,
      activeRoleId: 'farmer',
      isOffline: true,
      farmId: widget.dashboardController.state.selectedFarmId,
    );

    final PersonalizedPredictionEngine engine = PersonalizedPredictionEngine(
      diseaseService: DiseaseTfliteService(),
      cropRfService: _rfService,
      cropIntelligenceAgent: CropIntelligenceAgent(),
    );

    final PersonalizedPredictionReport report = await engine.recommendCrops(
      contextBundle: bundle,
      nitrogenOverride: _tryParse(_nCtrl),
      phosphorusOverride: _tryParse(_pCtrl),
      potassiumOverride: _tryParse(_kCtrl),
      phOverride: _tryParse(_phCtrl),
      temperatureOverride: _tryParse(_tempCtrl),
      humidityOverride: _tryParse(_humCtrl),
      rainfallOverride: _tryParse(_rainCtrl),
    );

    if (!mounted) return;
    setState(() {
      _report = report;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Crop Recommendation (ML + Rules)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Enter soil & climate measurements or use values pre-filled from your Digital Farm Profile. Missing fields are never invented — when incomplete, the Crop Intelligence Agent provides rule-based fallback guidance.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _nCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Nitrogen (kg/ha)',
                    helperText: _npkFromFarm ? 'From Farm Profile' : 'Manual',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _pCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Phosphorus (kg/ha)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _kCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Potassium (kg/ha)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _phCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Soil pH',
                    helperText: _phFromFarm ? 'From Farm Profile' : 'Manual',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _tempCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Temp (°C)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _humCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Humidity (%)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _rainCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Rainfall (mm)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _loading ? null : _runRecommendation,
            icon: const Icon(Icons.auto_graph_rounded),
            label: Text(_loading ? 'Evaluating...' : 'Recommend Suitable Crops'),
          ),
          if (_report != null) ...<Widget>[
            const SizedBox(height: 16),
            Card(
              color: colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Chip(label: Text('Method: ${_report!.method.id}')),
                    const SizedBox(height: 8),
                    Text(_report!.summary),
                    if (_report!.missingDataFields.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        'Missing inputs: ${_report!.missingDataFields.join(', ')}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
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
