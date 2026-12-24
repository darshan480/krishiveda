import 'package:flutter/material.dart';

import '../../../../data/models/crop_model.dart';
import '../../../../data/models/farm_model.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Add or edit a [CropRecord] bound to a farmer's [Farm] and [FarmPlot].
class CropFormScreen extends StatefulWidget {
  const CropFormScreen({
    super.key,
    required this.dashboardController,
    this.existingCrop,
    this.initialFarmId,
    this.initialPlotId,
  });

  final DashboardController dashboardController;
  final CropRecord? existingCrop;
  final String? initialFarmId;
  final String? initialPlotId;

  @override
  State<CropFormScreen> createState() => _CropFormScreenState();
}

class _CropFormScreenState extends State<CropFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _cropNameCtrl;
  late final TextEditingController _varietyCtrl;
  late final TextEditingController _areaCtrl;
  late final TextEditingController _expectedYieldCtrl;
  late final TextEditingController _previousCropCtrl;
  late final TextEditingController _notesCtrl;

  String? _farmId;
  String? _plotId;
  late DateTime _sowingDate;
  DateTime? _expectedHarvestDate;
  String _areaUnit = 'acre';
  String _season = 'kharif';
  String _growthStage = 'seedling';
  String _status = 'active';
  bool _submitting = false;

  static const List<String> _units = <String>[
    'acre',
    'hectare',
    'sqm',
    'guntha',
  ];

  static const List<String> _seasons = <String>[
    'kharif',
    'rabi',
    'zaid',
    'other',
  ];

  static const List<String> _stages = <String>[
    'sowing',
    'germination',
    'seedling',
    'vegetative',
    'flowering',
    'fruiting',
    'maturity',
    'harvest',
  ];

  static const List<String> _statuses = <String>[
    'planned',
    'active',
    'harvested',
    'failed',
    'archived',
  ];

  @override
  void initState() {
    super.initState();
    final CropRecord? existing = widget.existingCrop;
    final DashboardState state = widget.dashboardController.state;
    _farmId = existing?.farmId ??
        widget.initialFarmId ??
        state.selectedFarmId ??
        (state.activeFarms.isNotEmpty ? state.activeFarms.first.id : null);

    final List<FarmPlot> farmPlots =
        _farmId != null ? state.plotsForFarm(_farmId!) : <FarmPlot>[];
    _plotId = existing?.plotId ??
        widget.initialPlotId ??
        (farmPlots.isNotEmpty ? farmPlots.first.id : null);

    _cropNameCtrl = TextEditingController(text: existing?.cropName ?? '');
    _varietyCtrl = TextEditingController(text: existing?.variety ?? '');
    _areaCtrl = TextEditingController(
      text: existing?.cultivatedArea?.toString() ?? '',
    );
    _expectedYieldCtrl = TextEditingController(
      text: existing?.estimatedYieldKg?.toString() ?? '',
    );
    _previousCropCtrl =
        TextEditingController(text: existing?.previousCropName ?? '');
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');

    _sowingDate = existing?.sowingDate.toLocal() ?? DateTime.now();
    _expectedHarvestDate = existing?.expectedHarvestDate?.toLocal();
    _areaUnit = existing?.areaUnit ?? 'acre';
    _season = existing?.season ?? 'kharif';
    _growthStage = existing?.growthStage ?? 'seedling';
    _status = existing?.status ?? 'active';
  }

  @override
  void dispose() {
    _cropNameCtrl.dispose();
    _varietyCtrl.dispose();
    _areaCtrl.dispose();
    _expectedYieldCtrl.dispose();
    _previousCropCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isSowing}) async {
    final DateTime initial = isSowing
        ? _sowingDate
        : (_expectedHarvestDate ??
            _sowingDate.add(const Duration(days: 90)));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isSowing) {
          _sowingDate = picked;
        } else {
          _expectedHarvestDate = picked;
        }
      });
    }
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null || _farmId == null || _plotId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both a farm and a plot first.'),
        ),
      );
      return;
    }

    if (_expectedHarvestDate != null &&
        _expectedHarvestDate!.isBefore(_sowingDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Expected harvest date cannot be earlier than sowing date.',
          ),
        ),
      );
      return;
    }

    setState(() => _submitting = true);

    final double? cultivatedArea = _areaCtrl.text.trim().isEmpty
        ? null
        : double.tryParse(_areaCtrl.text.trim());
    final double? estimatedYield = _expectedYieldCtrl.text.trim().isEmpty
        ? null
        : double.tryParse(_expectedYieldCtrl.text.trim());

    final CropRecord? existing = widget.existingCrop;
    bool ok;
    if (existing == null) {
      final CropRecord created = CropRecord(
        ownerId: uid,
        farmId: _farmId!,
        plotId: _plotId!,
        cropName: _cropNameCtrl.text.trim(),
        variety:
            _varietyCtrl.text.trim().isEmpty ? null : _varietyCtrl.text.trim(),
        sowingDate: _sowingDate,
        expectedHarvestDate: _expectedHarvestDate,
        cultivatedArea: cultivatedArea,
        areaUnit: _areaUnit,
        season: _season,
        growthStage: _growthStage,
        estimatedYieldKg: estimatedYield,
        previousCropName: _previousCropCtrl.text.trim().isEmpty
            ? null
            : _previousCropCtrl.text.trim(),
        status: _status,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      ok = await widget.dashboardController.createCrop(created) != null;
    } else {
      final CropRecord updated = existing.copyWith(
        cropName: _cropNameCtrl.text.trim(),
        variety:
            _varietyCtrl.text.trim().isEmpty ? null : _varietyCtrl.text.trim(),
        sowingDate: _sowingDate,
        expectedHarvestDate: _expectedHarvestDate,
        cultivatedArea: cultivatedArea,
        areaUnit: _areaUnit,
        season: _season,
        growthStage: _growthStage,
        estimatedYieldKg: estimatedYield,
        previousCropName: _previousCropCtrl.text.trim().isEmpty
            ? null
            : _previousCropCtrl.text.trim(),
        status: _status,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      ok = await widget.dashboardController.updateCrop(updated);
    }

    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      final String msg = widget.dashboardController.state.errorMessage ??
          'Unable to save crop record.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = widget.existingCrop != null;
    final DashboardState state = widget.dashboardController.state;
    final List<Farm> farms = state.activeFarms;
    final List<FarmPlot> plots =
        _farmId != null ? state.plotsForFarm(_farmId!) : <FarmPlot>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Crop Record' : 'Add Crop'),
      ),
      body: farms.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Create a farm and at least one plot before adding crops.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: _farmId,
                    decoration: const InputDecoration(
                      labelText: 'Farm *',
                      prefixIcon: Icon(Icons.agriculture_outlined),
                    ),
                    items: farms
                        .map(
                          (Farm f) => DropdownMenuItem<String>(
                            value: f.id,
                            child: Text(f.name),
                          ),
                        )
                        .toList(),
                    onChanged: isEdit
                        ? null
                        : (String? value) {
                            setState(() {
                              _farmId = value;
                              final List<FarmPlot> nextPlots = value != null
                                  ? state.plotsForFarm(value)
                                  : <FarmPlot>[];
                              _plotId = nextPlots.isNotEmpty
                                  ? nextPlots.first.id
                                  : null;
                            });
                          },
                    validator: (String? v) =>
                        v == null ? 'Please select a farm.' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue:
                        plots.any((FarmPlot p) => p.id == _plotId) ? _plotId : null,
                    decoration: const InputDecoration(
                      labelText: 'Plot *',
                      prefixIcon: Icon(Icons.grid_view_outlined),
                    ),
                    items: plots
                        .map(
                          (FarmPlot p) => DropdownMenuItem<String>(
                            value: p.id,
                            child: Text(
                              '${p.name} (${p.area.toStringAsFixed(2)} ${p.areaUnit})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: isEdit
                        ? null
                        : (String? value) => setState(() => _plotId = value),
                    validator: (String? v) => v == null
                        ? 'Add a plot to this farm before adding crops.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _cropNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Crop Name *',
                      hintText: 'e.g., Soybean, Wheat, Tomato',
                      prefixIcon: Icon(Icons.grass_rounded),
                    ),
                    validator: (String? v) => (v == null || v.trim().isEmpty)
                        ? 'Crop name is required.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _varietyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Crop Variety (Optional)',
                      hintText: 'e.g., JS-335, Lokwan',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(isSowing: true),
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text('Sown: ${_formatDate(_sowingDate)}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(isSowing: false),
                          icon: const Icon(Icons.event_available_outlined),
                          label: Text(
                            _expectedHarvestDate == null
                                ? 'Harvest Date'
                                : 'Harvest: ${_formatDate(_expectedHarvestDate!)}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _areaCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Cultivated Area',
                          ),
                          validator: (String? v) {
                            if (v == null || v.trim().isEmpty) {
                              return null;
                            }
                            final double? parsed = double.tryParse(v.trim());
                            if (parsed == null || parsed <= 0) {
                              return 'Must be > 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _areaUnit,
                          decoration: const InputDecoration(labelText: 'Unit'),
                          items: _units
                              .map(
                                (String u) => DropdownMenuItem<String>(
                                  value: u,
                                  child: Text(u),
                                ),
                              )
                              .toList(),
                          onChanged: (String? v) {
                            if (v != null) {
                              setState(() => _areaUnit = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _season,
                          decoration:
                              const InputDecoration(labelText: 'Season'),
                          items: _seasons
                              .map(
                                (String s) => DropdownMenuItem<String>(
                                  value: s,
                                  child: Text(
                                    s[0].toUpperCase() + s.substring(1),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (String? v) {
                            if (v != null) {
                              setState(() => _season = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _status,
                          decoration:
                              const InputDecoration(labelText: 'Status'),
                          items: _statuses
                              .map(
                                (String s) => DropdownMenuItem<String>(
                                  value: s,
                                  child: Text(
                                    s[0].toUpperCase() + s.substring(1),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (String? v) {
                            if (v != null) {
                              setState(() => _status = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _growthStage,
                    decoration:
                        const InputDecoration(labelText: 'Growth Stage'),
                    items: _stages
                        .map(
                          (String s) => DropdownMenuItem<String>(
                            value: s,
                            child: Text(s[0].toUpperCase() + s.substring(1)),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) {
                      if (v != null) {
                        setState(() => _growthStage = v);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _expectedYieldCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Expected Yield (kg, optional)',
                    ),
                    validator: (String? v) {
                      if (v == null || v.trim().isEmpty) {
                        return null;
                      }
                      final double? parsed = double.tryParse(v.trim());
                      if (parsed == null || parsed < 0) {
                        return 'Cannot be negative';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _previousCropCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Previous Crop on Plot (Optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Notes',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      _submitting
                          ? 'Saving...'
                          : (isEdit ? 'Save Crop Changes' : 'Save Crop'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
