import 'package:flutter/material.dart';

import '../../../../core/utils/area_converter.dart';
import '../../../../data/models/crop_model.dart';
import '../../../../data/models/farm_model.dart';
import '../../../crop/presentation/screens/my_crops_screen.dart';
import '../../../home/presentation/dashboard_controller.dart';
import 'farm_form_screen.dart';
import 'soil_profile_screen.dart';
import 'water_irrigation_screen.dart';

/// Displays farm details, plots (add/edit/archive), soil & water links, and crops.
class FarmDetailScreen extends StatelessWidget {
  const FarmDetailScreen({
    super.key,
    required this.dashboardController,
    required this.farmId,
  });

  final DashboardController dashboardController;
  final String farmId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: dashboardController,
      builder: (BuildContext context, _) {
        final DashboardState state = dashboardController.state;
        final Farm? farm = state.farms
            .cast<Farm?>()
            .firstWhere((Farm? f) => f?.id == farmId, orElse: () => null);
        if (farm == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Farm Details')),
            body: const Center(child: Text('Farm not found.')),
          );
        }

        final List<FarmPlot> plots = state.plotsForFarm(farm.id);
        final List<CropRecord> farmCrops = state.cropsForFarm(farm.id);
        final int soilCount = state.soilForFarm(farm.id).length;
        final int waterCount = state.waterForFarm(farm.id).length;

        return Scaffold(
          appBar: AppBar(
            title: Text(farm.name),
            actions: <Widget>[
              IconButton(
                tooltip: 'Edit Farm',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FarmFormScreen(
                      dashboardController: dashboardController,
                      existingFarm: farm,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: farm.isArchived ? 'Unarchive Farm' : 'Archive Farm',
                icon: Icon(
                  farm.isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                ),
                onPressed: () => dashboardController.updateFarm(
                  farm.copyWith(isArchived: !farm.isArchived),
                ),
              ),
              IconButton(
                tooltip: 'Delete Farm',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _confirmDelete(context, farm),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _infoRow('Location', farm.locationName),
                        if (farm.district != null || farm.state != null)
                          _infoRow(
                            'Region',
                            <String?>[farm.district, farm.state]
                                .where((String? s) => s != null)
                                .join(', '),
                          ),
                        _infoRow(
                          'Total Area',
                          '${farm.totalArea} ${farm.areaUnit}',
                        ),
                        if (farm.farmingMethod != null)
                          _infoRow('Method', farm.farmingMethod!),
                        if (farm.ownershipType != null)
                          _infoRow('Ownership', farm.ownershipType!),
                        if (farm.soilType != null)
                          _infoRow('Soil Type', farm.soilType!),
                        if (farm.primaryWaterSource != null)
                          _infoRow('Water Source', farm.primaryWaterSource!),
                        if (farm.notes != null) _infoRow('Notes', farm.notes!),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SoilProfileScreen(
                              dashboardController: dashboardController,
                              farm: farm,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.layers_outlined, size: 18),
                        label: Text('Soil ($soilCount)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WaterIrrigationScreen(
                              dashboardController: dashboardController,
                              farm: farm,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.water_drop_outlined, size: 18),
                        label: Text('Water ($waterCount)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MyCropsScreen(
                        dashboardController: dashboardController,
                        initialFarmId: farm.id,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.eco_outlined, size: 18),
                  label: Text('Crops on this Farm (${farmCrops.length})'),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Plots (${plots.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _showPlotDialog(context, farm),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Plot'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (plots.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No plots added to ${farm.name} yet.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                else
                  ...plots.map(
                    (FarmPlot p) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.grid_on_rounded),
                        title: Text(p.name),
                        subtitle: Text(
                          '${p.area} ${p.areaUnit}'
                          '${p.soilType != null ? ' • ${p.soilType}' : ''}'
                          '${p.irrigationMethod != null ? ' • ${p.irrigationMethod}' : ''}',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (String action) {
                            if (action == 'edit') {
                              _showPlotDialog(context, farm, existing: p);
                            } else if (action == 'archive') {
                              dashboardController.updatePlot(
                                p.copyWith(isArchived: true),
                              );
                            } else if (action == 'delete') {
                              dashboardController.deletePlot(p.id);
                            }
                          },
                          itemBuilder: (_) => const <PopupMenuEntry<String>>[
                            PopupMenuItem<String>(
                              value: 'edit',
                              child: Text('Edit Plot'),
                            ),
                            PopupMenuItem<String>(
                              value: 'archive',
                              child: Text('Archive Plot'),
                            ),
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Text('Delete Plot'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Farm farm) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete Farm?'),
        content: Text(
          'Remove "${farm.name}"? Related plots and crops are preserved in history or cascaded safely. Consider Archiving if you want to keep historical records.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await dashboardController.deleteFarm(farm.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _showPlotDialog(
    BuildContext context,
    Farm farm, {
    FarmPlot? existing,
  }) async {
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    final TextEditingController nameCtrl =
        TextEditingController(text: existing?.name ?? '');
    final TextEditingController areaCtrl = TextEditingController(
      text: existing != null ? existing.area.toString() : '',
    );
    final TextEditingController soilCtrl =
        TextEditingController(text: existing?.soilType ?? '');
    final TextEditingController irrigationCtrl =
        TextEditingController(text: existing?.irrigationMethod ?? '');
    String unit = existing?.areaUnit ?? farm.areaUnit;

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(existing == null ? 'Add Land Plot' : 'Edit Land Plot'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextFormField(
                  controller: nameCtrl,
                  validator: (String? v) =>
                      (v ?? '').trim().isEmpty ? 'Enter plot name.' : null,
                  decoration: const InputDecoration(labelText: 'Plot Name'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: areaCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (String? v) {
                          final double? n = double.tryParse((v ?? '').trim());
                          return (n == null || n <= 0)
                              ? 'Enter area > 0.'
                              : null;
                        },
                        decoration: const InputDecoration(labelText: 'Area'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: unit,
                        decoration: const InputDecoration(labelText: 'Unit'),
                        items: LandAreaUnit.values
                            .map(
                              (LandAreaUnit u) => DropdownMenuItem<String>(
                                value: u.id,
                                child: Text(u.label),
                              ),
                            )
                            .toList(),
                        onChanged: (String? v) {
                          if (v != null) unit = v;
                        },
                      ),
                    ),
                  ],
                ),
                TextFormField(
                  controller: soilCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Soil Type (Optional)'),
                ),
                TextFormField(
                  controller: irrigationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Irrigation Method (Optional)',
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
      final double parsedArea = double.parse(areaCtrl.text.trim());
      if (existing == null) {
        final FarmPlot? created = await dashboardController.createPlot(
          farmId: farm.id,
          name: nameCtrl.text.trim(),
          area: parsedArea,
          areaUnit: unit,
          soilType:
              soilCtrl.text.trim().isEmpty ? null : soilCtrl.text.trim(),
          irrigationMethod: irrigationCtrl.text.trim().isEmpty
              ? null
              : irrigationCtrl.text.trim(),
        );
        if (created == null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                dashboardController.state.errorMessage ??
                    'Plot area validation failed.',
              ),
            ),
          );
        }
      } else {
        final bool ok = await dashboardController.updatePlot(
          existing.copyWith(
            name: nameCtrl.text.trim(),
            area: parsedArea,
            areaUnit: unit,
            soilType:
                soilCtrl.text.trim().isEmpty ? null : soilCtrl.text.trim(),
            irrigationMethod: irrigationCtrl.text.trim().isEmpty
                ? null
                : irrigationCtrl.text.trim(),
          ),
        );
        if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                dashboardController.state.errorMessage ??
                    'Plot update failed.',
              ),
            ),
          );
        }
      }
    }

    nameCtrl.dispose();
    areaCtrl.dispose();
    soilCtrl.dispose();
    irrigationCtrl.dispose();
  }
}
