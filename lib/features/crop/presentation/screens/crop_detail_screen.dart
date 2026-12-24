import 'package:flutter/material.dart';

import '../../../../data/models/crop_model.dart';
import '../../../../data/models/farm_model.dart';
import '../../../home/presentation/dashboard_controller.dart';
import 'crop_form_screen.dart';

/// Detailed crop view with Growth Timeline, Disease & Treatment History,
/// and Harvest Records.
class CropDetailScreen extends StatefulWidget {
  const CropDetailScreen({
    super.key,
    required this.dashboardController,
    required this.cropId,
  });

  final DashboardController dashboardController;
  final String cropId;

  @override
  State<CropDetailScreen> createState() => _CropDetailScreenState();
}

class _CropDetailScreenState extends State<CropDetailScreen> {
  bool _loadingChildren = true;
  List<CropGrowthRecord> _growth = <CropGrowthRecord>[];
  List<CropDiseaseRecord> _diseases = <CropDiseaseRecord>[];
  List<CropTreatmentRecord> _treatments = <CropTreatmentRecord>[];
  List<HarvestRecord> _harvests = <HarvestRecord>[];

  @override
  void initState() {
    super.initState();
    _loadChildRecords();
  }

  Future<void> _loadChildRecords() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) {
      return;
    }
    setState(() => _loadingChildren = true);
    try {
      final repo = widget.dashboardController.cropRepository;
      final List<dynamic> results = await Future.wait<dynamic>(<Future<dynamic>>[
        repo.listGrowthRecordsForCrop(widget.cropId, ownerId: uid),
        repo.listDiseasesForCrop(widget.cropId, ownerId: uid),
        repo.listTreatmentsForCrop(widget.cropId, ownerId: uid),
        repo.listHarvestsForCrop(widget.cropId, ownerId: uid),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _growth = results[0] as List<CropGrowthRecord>;
        _diseases = results[1] as List<CropDiseaseRecord>;
        _treatments = results[2] as List<CropTreatmentRecord>;
        _harvests = results[3] as List<HarvestRecord>;
        _loadingChildren = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _loadingChildren = false);
      }
    }
  }

  String _fmtDate(DateTime dt) {
    final DateTime local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  Future<void> _showAddGrowthDialog(CropRecord crop) async {
    String stage = crop.growthStage;
    final TextEditingController conditionCtrl = TextEditingController();
    final TextEditingController heightCtrl = TextEditingController();
    final TextEditingController notesCtrl = TextEditingController();

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Record Growth Observation'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                initialValue: stage,
                decoration: const InputDecoration(labelText: 'Growth Stage'),
                items: const <String>[
                  'sowing',
                  'germination',
                  'seedling',
                  'vegetative',
                  'flowering',
                  'fruiting',
                  'maturity',
                  'harvest',
                ]
                    .map(
                      (String s) => DropdownMenuItem<String>(
                        value: s,
                        child: Text(s[0].toUpperCase() + s.substring(1)),
                      ),
                    )
                    .toList(),
                onChanged: (String? v) {
                  if (v != null) stage = v;
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: conditionCtrl,
                decoration: const InputDecoration(
                  labelText: 'Plant Condition',
                  hintText: 'e.g., Healthy, Slight yellowing',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: heightCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Plant Height (cm, optional)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Observations'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final String? uid =
                  widget.dashboardController.authController.state.activeUserId;
              if (uid == null) return;
              final double? h = heightCtrl.text.trim().isEmpty
                  ? null
                  : double.tryParse(heightCtrl.text.trim());
              if (h != null && h < 0) return;
              final bool ok = await widget.dashboardController.addGrowthRecord(
                CropGrowthRecord(
                  ownerId: uid,
                  cropRecordId: crop.id,
                  growthStage: stage,
                  plantCondition: conditionCtrl.text.trim().isEmpty
                      ? null
                      : conditionCtrl.text.trim(),
                  heightCm: h,
                  notes: notesCtrl.text.trim().isEmpty
                      ? null
                      : notesCtrl.text.trim(),
                ),
              );
              if (ok && stage != crop.growthStage) {
                await widget.dashboardController.updateCrop(
                  crop.copyWith(growthStage: stage),
                );
              }
              if (ctx.mounted) {
                Navigator.of(ctx).pop(ok);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await _loadChildRecords();
    }
  }

  Future<void> _showAddDiseaseDialog(CropRecord crop) async {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController symptomsCtrl = TextEditingController();
    final TextEditingController areaCtrl = TextEditingController();
    String severity = 'moderate';

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Log Farmer-Reported Symptoms'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Manual entries are marked Farmer-Reported. Automated ML leaf screening will arrive in Phase 8.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Suspected Disease / Issue *',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: symptomsCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Observed Symptoms',
                  hintText: 'e.g., Brown spots on lower leaves',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: areaCtrl,
                decoration: const InputDecoration(
                  labelText: 'Affected Area (e.g., North corner)',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: severity,
                decoration: const InputDecoration(labelText: 'Severity'),
                items: const <String>['low', 'moderate', 'high', 'critical']
                    .map(
                      (String s) => DropdownMenuItem<String>(
                        value: s,
                        child: Text(s.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (String? v) {
                  if (v != null) severity = v;
                },
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final String? uid =
                  widget.dashboardController.authController.state.activeUserId;
              if (uid == null || nameCtrl.text.trim().isEmpty) return;
              final bool ok = await widget.dashboardController.addDiseaseRecord(
                CropDiseaseRecord(
                  ownerId: uid,
                  cropRecordId: crop.id,
                  diseaseName: nameCtrl.text.trim(),
                  severity: severity,
                  detectionSource: 'manual',
                  diagnosisStatus: 'farmer_reported',
                  affectedArea: areaCtrl.text.trim().isEmpty
                      ? null
                      : areaCtrl.text.trim(),
                  symptoms: symptomsCtrl.text.trim().isEmpty
                      ? null
                      : symptomsCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) {
                Navigator.of(ctx).pop(ok);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await _loadChildRecords();
    }
  }

  Future<void> _showAddTreatmentDialog(CropRecord crop) async {
    final TextEditingController inputCtrl = TextEditingController();
    final TextEditingController dosageCtrl = TextEditingController();
    final TextEditingController notesCtrl = TextEditingController();
    String treatmentType = 'organic';

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Log Treatment Applied'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                initialValue: treatmentType,
                decoration:
                    const InputDecoration(labelText: 'Treatment Type'),
                items: const <String>[
                  'organic',
                  'fertilizer',
                  'pesticide',
                  'fungicide',
                  'bio_control',
                ]
                    .map(
                      (String t) => DropdownMenuItem<String>(
                        value: t,
                        child: Text(t.replaceAll('_', ' ').toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (String? v) {
                  if (v != null) treatmentType = v;
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: inputCtrl,
                decoration: const InputDecoration(
                  labelText: 'Input / Product Name *',
                  hintText: 'e.g., Neem oil, Vermicompost',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dosageCtrl,
                decoration: const InputDecoration(
                  labelText: 'Applied Quantity / Dosage (recorded)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final String? uid =
                  widget.dashboardController.authController.state.activeUserId;
              if (uid == null || inputCtrl.text.trim().isEmpty) return;
              final bool ok =
                  await widget.dashboardController.addTreatmentRecord(
                CropTreatmentRecord(
                  ownerId: uid,
                  cropRecordId: crop.id,
                  treatmentType: treatmentType,
                  inputName: inputCtrl.text.trim(),
                  dosage: dosageCtrl.text.trim().isEmpty
                      ? null
                      : dosageCtrl.text.trim(),
                  notes: notesCtrl.text.trim().isEmpty
                      ? null
                      : notesCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) {
                Navigator.of(ctx).pop(ok);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await _loadChildRecords();
    }
  }

  Future<void> _showAddHarvestDialog(CropRecord crop) async {
    final TextEditingController totalCtrl = TextEditingController();
    final TextEditingController marketableCtrl = TextEditingController();
    final TextEditingController recoverableCtrl =
        TextEditingController(text: '0');
    final TextEditingController unusableCtrl = TextEditingController(text: '0');
    final TextEditingController notesCtrl = TextEditingController();
    String? validationError;

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, void Function(void Function()) setLocal) {
          return AlertDialog(
            title: const Text('Record Harvest'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: totalCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Total Harvested Quantity (kg) *',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: marketableCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Marketable Produce (kg)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: recoverableCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Recoverable Waste (kg, for Waste-to-Wealth)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: unusableCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Unusable Waste (kg)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                  if (validationError != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      validationError!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final String? uid = widget
                      .dashboardController.authController.state.activeUserId;
                  final double? total = double.tryParse(totalCtrl.text.trim());
                  final double marketable =
                      double.tryParse(marketableCtrl.text.trim()) ?? 0;
                  final double recoverable =
                      double.tryParse(recoverableCtrl.text.trim()) ?? 0;
                  final double unusable =
                      double.tryParse(unusableCtrl.text.trim()) ?? 0;

                  if (uid == null || total == null || total <= 0) {
                    setLocal(
                      () => validationError =
                          'Enter a positive harvested quantity.',
                    );
                    return;
                  }
                  if (marketable + recoverable + unusable > total + 0.0001) {
                    setLocal(
                      () => validationError =
                          'Marketable + waste quantities cannot exceed total harvested quantity.',
                    );
                    return;
                  }
                  final bool ok =
                      await widget.dashboardController.addHarvestRecord(
                    HarvestRecord(
                      ownerId: uid,
                      cropRecordId: crop.id,
                      harvestedAt: DateTime.now(),
                      quantityKg: total,
                      expectedYieldKg: crop.estimatedYieldKg,
                      marketableQuantity: marketableCtrl.text.trim().isEmpty
                          ? null
                          : marketable,
                      recoverableWasteKg: recoverable,
                      unusableWasteKg: unusable,
                      notes: notesCtrl.text.trim().isEmpty
                          ? null
                          : notesCtrl.text.trim(),
                    ),
                  );
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop(ok);
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (saved == true) {
      await _loadChildRecords();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.dashboardController,
      builder: (BuildContext context, _) {
        final DashboardState state = widget.dashboardController.state;
        final CropRecord? crop = state.crops
            .where((CropRecord c) => c.id == widget.cropId)
            .firstOrNull;
        if (crop == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Crop Details')),
            body: const Center(child: Text('Crop record not found.')),
          );
        }

        final Farm? farm =
            state.farms.where((Farm f) => f.id == crop.farmId).firstOrNull;
        final FarmPlot? plot =
            state.plots.where((FarmPlot p) => p.id == crop.plotId).firstOrNull;

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(crop.cropName),
              actions: <Widget>[
                IconButton(
                  tooltip: 'Edit Crop',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CropFormScreen(
                          dashboardController: widget.dashboardController,
                          existingCrop: crop,
                        ),
                      ),
                    );
                  },
                ),
                if (crop.status != 'archived')
                  IconButton(
                    tooltip: 'Archive Crop',
                    icon: const Icon(Icons.archive_outlined),
                    onPressed: () async {
                      await widget.dashboardController.updateCrop(
                        crop.copyWith(status: 'archived'),
                      );
                    },
                  ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                tabs: <Tab>[
                  Tab(text: 'Overview'),
                  Tab(text: 'Growth'),
                  Tab(text: 'Health'),
                  Tab(text: 'Harvest'),
                ],
              ),
            ),
            body: TabBarView(
              children: <Widget>[
                // Overview Tab
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              crop.cropName +
                                  (crop.variety != null
                                      ? ' (${crop.variety})'
                                      : ''),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                Chip(label: Text('Status: ${crop.status}')),
                                Chip(label: Text('Stage: ${crop.growthStage}')),
                                Chip(label: Text('Season: ${crop.season}')),
                              ],
                            ),
                            const Divider(height: 24),
                            Text('Farm: ${farm?.name ?? crop.farmId}'),
                            Text('Plot: ${plot?.name ?? crop.plotId}'),
                            Text('Sowing Date: ${_fmtDate(crop.sowingDate)}'),
                            if (crop.expectedHarvestDate != null)
                              Text(
                                'Expected Harvest: ${_fmtDate(crop.expectedHarvestDate!)}',
                              ),
                            if (crop.cultivatedArea != null)
                              Text(
                                'Area: ${crop.cultivatedArea!.toStringAsFixed(2)} ${crop.areaUnit}',
                              ),
                            if (crop.estimatedYieldKg != null)
                              Text(
                                'Expected Yield: ${crop.estimatedYieldKg!.toStringAsFixed(1)} kg',
                              ),
                            if (crop.previousCropName != null)
                              Text('Previous Crop: ${crop.previousCropName}'),
                            if (crop.notes != null && crop.notes!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text('Notes: ${crop.notes}'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Growth Timeline Tab
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: () => _showAddGrowthDialog(crop),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Growth Observation'),
                    ),
                    const SizedBox(height: 12),
                    if (_loadingChildren)
                      const Center(child: CircularProgressIndicator())
                    else if (_growth.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'No growth observations recorded yet. Record observations to build a crop timeline.',
                          ),
                        ),
                      )
                    else
                      ..._growth.map(
                        (CropGrowthRecord g) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: colorScheme.primaryContainer,
                              child: Icon(
                                Icons.timeline_rounded,
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                            title: Text(
                              '${g.growthStage.toUpperCase()} • ${_fmtDate(g.observedAt)}',
                            ),
                            subtitle: Text(
                              <String>[
                                if (g.plantCondition != null) g.plantCondition!,
                                if (g.heightCm != null)
                                  'Height: ${g.heightCm!.toStringAsFixed(1)} cm',
                                if (g.notes != null) g.notes!,
                              ].join(' • '),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                // Disease & Treatment History Tab
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _showAddDiseaseDialog(crop),
                            icon: const Icon(Icons.healing_outlined),
                            label: const Text('Log Symptoms'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showAddTreatmentDialog(crop),
                            icon: const Icon(Icons.science_outlined),
                            label: const Text('Log Treatment'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Disease & Symptom Records',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    if (_diseases.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(14),
                          child: Text('No disease records logged.'),
                        ),
                      )
                    else
                      ..._diseases.map(
                        (CropDiseaseRecord d) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Icons.bug_report_outlined),
                            title: Text(d.diseaseName),
                            subtitle: Text(
                              '${d.diagnosisStatus.replaceAll('_', ' ')} • ${d.severity.toUpperCase()} • ${_fmtDate(d.detectedAt)}'
                              '${d.symptoms != null ? '\n${d.symptoms}' : ''}',
                            ),
                            isThreeLine: d.symptoms != null,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      'Treatment History',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    if (_treatments.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(14),
                          child: Text('No treatments logged.'),
                        ),
                      )
                    else
                      ..._treatments.map(
                        (CropTreatmentRecord t) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Icons.medication_outlined),
                            title: Text('${t.inputName} (${t.treatmentType})'),
                            subtitle: Text(
                              '${_fmtDate(t.appliedAt)}'
                              '${t.dosage != null ? ' • ${t.dosage}' : ''}'
                              '${t.notes != null ? ' • ${t.notes}' : ''}',
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                // Harvest Records Tab
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: () => _showAddHarvestDialog(crop),
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: const Text('Record Harvest'),
                    ),
                    const SizedBox(height: 12),
                    if (_harvests.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'No harvest records yet. Recorded harvests can later feed Produce and Waste-to-Wealth marketplaces after your explicit approval.',
                          ),
                        ),
                      )
                    else
                      ..._harvests.map(
                        (HarvestRecord h) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: const Icon(Icons.agriculture_rounded),
                            title: Text(
                              '${h.quantityKg.toStringAsFixed(1)} kg on ${_fmtDate(h.harvestedAt)}',
                            ),
                            subtitle: Text(
                              'Marketable: ${(h.marketableQuantity ?? 0).toStringAsFixed(1)} kg • '
                              'Recoverable Waste: ${h.recoverableWasteKg.toStringAsFixed(1)} kg • '
                              'Unusable: ${h.unusableWasteKg.toStringAsFixed(1)} kg',
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
