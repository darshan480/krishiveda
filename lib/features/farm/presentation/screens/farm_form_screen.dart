import 'package:flutter/material.dart';

import '../../../../core/utils/area_converter.dart';
import '../../../../data/models/farm_model.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Add or edit a [Farm] with full Phase 5 fields and unit support.
class FarmFormScreen extends StatefulWidget {
  const FarmFormScreen({
    super.key,
    required this.dashboardController,
    this.existingFarm,
  });

  final DashboardController dashboardController;
  final Farm? existingFarm;

  @override
  State<FarmFormScreen> createState() => _FarmFormScreenState();
}

class _FarmFormScreenState extends State<FarmFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  late final TextEditingController _districtController;
  late final TextEditingController _stateController;
  late final TextEditingController _areaController;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;
  late final TextEditingController _methodController;
  late final TextEditingController _ownershipController;
  late final TextEditingController _soilController;
  late final TextEditingController _waterController;
  late final TextEditingController _notesController;
  String _areaUnit = 'acre';
  bool _saving = false;

  bool get _isEditing => widget.existingFarm != null;

  @override
  void initState() {
    super.initState();
    final Farm? f = widget.existingFarm;
    _nameController = TextEditingController(text: f?.name ?? '');
    _locationController = TextEditingController(text: f?.locationName ?? '');
    _districtController = TextEditingController(text: f?.district ?? '');
    _stateController = TextEditingController(text: f?.state ?? '');
    _areaController =
        TextEditingController(text: f != null ? f.totalArea.toString() : '');
    _latController =
        TextEditingController(text: f?.latitude?.toString() ?? '');
    _lngController =
        TextEditingController(text: f?.longitude?.toString() ?? '');
    _methodController = TextEditingController(text: f?.farmingMethod ?? '');
    _ownershipController =
        TextEditingController(text: f?.ownershipType ?? '');
    _soilController = TextEditingController(text: f?.soilType ?? '');
    _waterController =
        TextEditingController(text: f?.primaryWaterSource ?? '');
    _notesController = TextEditingController(text: f?.notes ?? '');
    _areaUnit = f?.areaUnit ?? 'acre';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _districtController.dispose();
    _stateController.dispose();
    _areaController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _methodController.dispose();
    _ownershipController.dispose();
    _soilController.dispose();
    _waterController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final double area = double.parse(_areaController.text.trim());
    final double? lat = _latController.text.trim().isEmpty
        ? null
        : double.tryParse(_latController.text.trim());
    final double? lng = _lngController.text.trim().isEmpty
        ? null
        : double.tryParse(_lngController.text.trim());

    bool ok = false;
    if (_isEditing) {
      ok = await widget.dashboardController.updateFarm(
        widget.existingFarm!.copyWith(
          name: _nameController.text.trim(),
          locationName: _locationController.text.trim(),
          district: _opt(_districtController),
          state: _opt(_stateController),
          latitude: lat,
          longitude: lng,
          totalArea: area,
          areaUnit: _areaUnit,
          farmingMethod: _opt(_methodController),
          ownershipType: _opt(_ownershipController),
          soilType: _opt(_soilController),
          primaryWaterSource: _opt(_waterController),
          notes: _opt(_notesController),
        ),
      );
    } else {
      final Farm? created = await widget.dashboardController.createFarm(
        name: _nameController.text.trim(),
        locationName: _locationController.text.trim(),
        district: _opt(_districtController),
        stateName: _opt(_stateController),
        latitude: lat,
        longitude: lng,
        totalArea: area,
        areaUnit: _areaUnit,
        farmingMethod: _opt(_methodController),
        ownershipType: _opt(_ownershipController),
        soilType: _opt(_soilController),
        primaryWaterSource: _opt(_waterController),
        notes: _opt(_notesController),
      );
      ok = created != null;
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.dashboardController.state.errorMessage ??
                'Could not save farm.',
          ),
        ),
      );
    }
  }

  String? _opt(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Farm' : 'Add Farm')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextFormField(
                  controller: _nameController,
                  validator: (String? v) =>
                      (v ?? '').trim().isEmpty ? 'Enter farm name.' : null,
                  decoration: const InputDecoration(
                    labelText: 'Farm Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _locationController,
                  validator: (String? v) => (v ?? '').trim().isEmpty
                      ? 'Enter village or locality.'
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Village / Locality',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _districtController,
                        decoration: const InputDecoration(
                          labelText: 'District',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stateController,
                        decoration: const InputDecoration(
                          labelText: 'State',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _areaController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (String? v) {
                          final double? n = double.tryParse((v ?? '').trim());
                          return (n == null || n <= 0)
                              ? 'Enter area > 0.'
                              : null;
                        },
                        decoration: const InputDecoration(
                          labelText: 'Total Area',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _areaUnit,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          border: OutlineInputBorder(),
                        ),
                        items: LandAreaUnit.values
                            .map(
                              (LandAreaUnit u) => DropdownMenuItem<String>(
                                value: u.id,
                                child: Text(u.label),
                              ),
                            )
                            .toList(),
                        onChanged: (String? v) {
                          if (v != null) setState(() => _areaUnit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _methodController,
                        decoration: const InputDecoration(
                          labelText: 'Farming Method',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _ownershipController,
                        decoration: const InputDecoration(
                          labelText: 'Ownership / Lease',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _latController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'GPS Latitude (Opt)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _lngController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'GPS Longitude (Opt)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _soilController,
                  decoration: const InputDecoration(
                    labelText: 'Primary Soil Type',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _waterController,
                  decoration: const InputDecoration(
                    labelText: 'Primary Water Source',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? 'Save Farm Changes' : 'Save Farm'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
