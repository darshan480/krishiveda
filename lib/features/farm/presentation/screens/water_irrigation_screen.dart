import 'package:flutter/material.dart';

import '../../../../data/models/farm_model.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Manages water sources and irrigation profiles for a [Farm].
class WaterIrrigationScreen extends StatelessWidget {
  const WaterIrrigationScreen({
    super.key,
    required this.dashboardController,
    required this.farm,
  });

  final DashboardController dashboardController;
  final Farm farm;

  static const List<String> _waterSourceTypes = <String>[
    'Borewell',
    'Open well',
    'Canal',
    'River',
    'Farm pond',
    'Rainwater harvesting',
    'Other',
  ];

  static const List<String> _irrigationMethods = <String>[
    'Drip irrigation',
    'Sprinkler irrigation',
    'Flood irrigation',
    'Furrow irrigation',
    'Rainfed farming',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Water & Irrigation • ${farm.name}')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: dashboardController,
          builder: (BuildContext context, _) {
            final List<WaterSource> sources =
                dashboardController.state.waterForFarm(farm.id);
            final List<IrrigationProfile> profiles =
                dashboardController.state.irrigationForFarm(farm.id);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Water Sources (${sources.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _addWaterDialog(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Source'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (sources.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No water sources recorded yet.'),
                    ),
                  )
                else
                  ...sources.map(
                    (WaterSource w) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.water_drop_outlined),
                        title: Text(w.sourceType),
                        subtitle: Text('Availability: ${w.availabilityStatus}'),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Irrigation Profiles (${profiles.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _addIrrigationDialog(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Method'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (profiles.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No irrigation profiles recorded yet.'),
                    ),
                  )
                else
                  ...profiles.map(
                    (IrrigationProfile i) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.opacity_rounded),
                        title: Text(i.method),
                        subtitle: Text(
                          '${i.waterUsageLiters != null ? 'Usage: ${i.waterUsageLiters} L • ' : ''}'
                          '${i.notes ?? 'Saved locally for Weather & Water Agent'}',
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _addWaterDialog(BuildContext context) async {
    String sourceType = _waterSourceTypes.first;
    String availability = 'year-round';
    final TextEditingController notesCtrl = TextEditingController();

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Add Water Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: sourceType,
              decoration: const InputDecoration(labelText: 'Source Type'),
              items: _waterSourceTypes
                  .map(
                    (String t) => DropdownMenuItem<String>(
                      value: t,
                      child: Text(t),
                    ),
                  )
                  .toList(),
              onChanged: (String? v) {
                if (v != null) sourceType = v;
              },
            ),
            DropdownButtonFormField<String>(
              initialValue: availability,
              decoration: const InputDecoration(labelText: 'Availability'),
              items: const <String>['year-round', 'seasonal', 'scarce']
                  .map(
                    (String a) => DropdownMenuItem<String>(
                      value: a,
                      child: Text(a),
                    ),
                  )
                  .toList(),
              onChanged: (String? v) {
                if (v != null) availability = v;
              },
            ),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(labelText: 'Notes (Optional)'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await dashboardController.saveWaterSource(
        WaterSource(
          ownerId: farm.ownerId,
          farmId: farm.id,
          sourceType: sourceType,
          availabilityStatus: availability,
          waterQualityNotes:
              notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
        ),
      );
    }
    notesCtrl.dispose();
  }

  Future<void> _addIrrigationDialog(BuildContext context) async {
    String method = _irrigationMethods.first;
    final TextEditingController usageCtrl = TextEditingController();
    final TextEditingController notesCtrl = TextEditingController();

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Add Irrigation Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: method,
              decoration: const InputDecoration(labelText: 'Irrigation Method'),
              items: _irrigationMethods
                  .map(
                    (String m) => DropdownMenuItem<String>(
                      value: m,
                      child: Text(m),
                    ),
                  )
                  .toList(),
              onChanged: (String? v) {
                if (v != null) method = v;
              },
            ),
            TextField(
              controller: usageCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Measured Water Usage Liters (Opt)',
              ),
            ),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(labelText: 'Notes (Optional)'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await dashboardController.saveIrrigationProfile(
        IrrigationProfile(
          ownerId: farm.ownerId,
          farmId: farm.id,
          method: method,
          lastIrrigatedAt: DateTime.now().toUtc(),
          waterUsageLiters: double.tryParse(usageCtrl.text.trim()),
          notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
        ),
      );
    }
    usageCtrl.dispose();
    notesCtrl.dispose();
  }
}
