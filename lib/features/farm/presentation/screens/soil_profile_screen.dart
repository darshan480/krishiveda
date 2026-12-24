import 'package:flutter/material.dart';

import '../../../../data/models/farm_model.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Manages soil test profiles for a [Farm] and optional [FarmPlot].
class SoilProfileScreen extends StatelessWidget {
  const SoilProfileScreen({
    super.key,
    required this.dashboardController,
    required this.farm,
  });

  final DashboardController dashboardController;
  final Farm farm;

  static const List<String> _soilTypes = <String>[
    'Black soil',
    'Red soil',
    'Alluvial soil',
    'Laterite soil',
    'Sandy soil',
    'Clay soil',
    'Loamy soil',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Soil Profile • ${farm.name}')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: dashboardController,
          builder: (BuildContext context, _) {
            final List<SoilProfile> profiles =
                dashboardController.state.soilForFarm(farm.id);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                if (profiles.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No soil test readings recorded yet. Unknown values stay blank — tap + to record measured values.',
                      ),
                    ),
                  )
                else
                  ...profiles.map(
                    (SoilProfile s) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.layers_rounded),
                        title: Text(s.soilType),
                        subtitle: Text(
                          'pH: ${s.ph?.toStringAsFixed(1) ?? 'Unknown'} • '
                          'NPK: ${s.nitrogenKgHa ?? '-'} / ${s.phosphorusKgHa ?? '-'} / ${s.potassiumKgHa ?? '-'} kg/ha'
                          '${s.moisturePct != null ? ' • Moisture: ${s.moisturePct}%' : ''}',
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addSoilDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Soil Record'),
      ),
    );
  }

  Future<void> _addSoilDialog(BuildContext context) async {
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    String soilType = _soilTypes.first;
    final TextEditingController phCtrl = TextEditingController();
    final TextEditingController nCtrl = TextEditingController();
    final TextEditingController pCtrl = TextEditingController();
    final TextEditingController kCtrl = TextEditingController();
    final TextEditingController moistureCtrl = TextEditingController();
    final TextEditingController organicCtrl = TextEditingController();
    final TextEditingController notesCtrl = TextEditingController();

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Record Soil Profile'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: soilType,
                  decoration: const InputDecoration(labelText: 'Soil Type'),
                  items: _soilTypes
                      .map(
                        (String t) => DropdownMenuItem<String>(
                          value: t,
                          child: Text(t),
                        ),
                      )
                      .toList(),
                  onChanged: (String? v) {
                    if (v != null) soilType = v;
                  },
                ),
                TextFormField(
                  controller: phCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (String? v) {
                    if ((v ?? '').trim().isEmpty) return null;
                    final double? ph = double.tryParse(v!.trim());
                    if (ph == null || ph < 0 || ph > 14) {
                      return 'pH must be 0.0 - 14.0';
                    }
                    return null;
                  },
                  decoration:
                      const InputDecoration(labelText: 'Soil pH (0-14, Opt)'),
                ),
                TextFormField(
                  controller: nCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Nitrogen kg/ha (Opt)'),
                ),
                TextFormField(
                  controller: pCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Phosphorus kg/ha (Opt)',
                  ),
                ),
                TextFormField(
                  controller: kCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Potassium kg/ha (Opt)',
                  ),
                ),
                TextFormField(
                  controller: moistureCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Moisture % (Opt)'),
                ),
                TextFormField(
                  controller: organicCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Organic Matter % (Opt)',
                  ),
                ),
                TextFormField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Observations / Source (Opt)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(context).pop(true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await dashboardController.saveSoilProfile(
        SoilProfile(
          ownerId: farm.ownerId,
          farmId: farm.id,
          soilType: soilType,
          ph: double.tryParse(phCtrl.text.trim()),
          nitrogenKgHa: double.tryParse(nCtrl.text.trim()),
          phosphorusKgHa: double.tryParse(pCtrl.text.trim()),
          potassiumKgHa: double.tryParse(kCtrl.text.trim()),
          moisturePct: double.tryParse(moistureCtrl.text.trim()),
          organicCarbonPct: double.tryParse(organicCtrl.text.trim()),
          testedAt: DateTime.now().toUtc(),
          sourceNotes:
              notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
        ),
      );
    }

    phCtrl.dispose();
    nCtrl.dispose();
    pCtrl.dispose();
    kCtrl.dispose();
    moistureCtrl.dispose();
    organicCtrl.dispose();
    notesCtrl.dispose();
  }
}
