import 'package:flutter/material.dart';

import '../../../../data/models/marketplace_models.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Equipment Rental Marketplace & Cold Storage Finder backed by SQLite.
class EquipmentAndStorageScreen extends StatefulWidget {
  const EquipmentAndStorageScreen({
    super.key,
    required this.marketplaceRepository,
    required this.dashboardController,
    this.initialTabIndex = 0,
  });

  final SqliteMarketplaceRepository marketplaceRepository;
  final DashboardController dashboardController;
  final int initialTabIndex;

  @override
  State<EquipmentAndStorageScreen> createState() =>
      _EquipmentAndStorageScreenState();
}

class _EquipmentAndStorageScreenState extends State<EquipmentAndStorageScreen> {
  List<EquipmentListing> _equipment = <EquipmentListing>[];
  List<ColdStorageListing> _storages = <ColdStorageListing>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    setState(() => _loading = true);
    final List<EquipmentListing> eq =
        await widget.marketplaceRepository.listEquipmentListings(ownerId: uid);
    final List<ColdStorageListing> st =
        await widget.marketplaceRepository.listColdStorageListings(ownerId: uid);
    if (!mounted) return;
    setState(() {
      _equipment = eq;
      _storages = st;
      _loading = false;
    });
  }

  Future<void> _addEquipmentDialog() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController rateCtrl = TextEditingController();
    final TextEditingController locCtrl = TextEditingController();
    String category = 'tractor';

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Add Equipment Listing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Equipment Name *'),
            ),
            DropdownButtonFormField<String>(
              initialValue: category,
              items: const <String>[
                'tractor',
                'harvester',
                'seeder',
                'sprayer',
                'rotavator',
                'irrigation',
                'other',
              ]
                  .map(
                    (String c) => DropdownMenuItem<String>(
                      value: c,
                      child: Text(c.toUpperCase()),
                    ),
                  )
                  .toList(),
              onChanged: (String? v) {
                if (v != null) category = v;
              },
            ),
            TextField(
              controller: rateCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Hourly Rate (INR) *'),
            ),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final double? rate = double.tryParse(rateCtrl.text.trim());
              if (nameCtrl.text.trim().isEmpty || rate == null || rate < 0) {
                return;
              }
              await widget.marketplaceRepository.createEquipmentListing(
                EquipmentListing(
                  ownerId: uid,
                  equipmentName: nameCtrl.text.trim(),
                  category: category,
                  hourlyRatePaise: (rate * 100).round(),
                  locationName: locCtrl.text.trim().isEmpty
                      ? null
                      : locCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) await _load();
  }

  Future<void> _addStorageDialog() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController capCtrl = TextEditingController();
    final TextEditingController rateCtrl = TextEditingController();
    final TextEditingController locCtrl = TextEditingController();

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Add Cold Storage Facility'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Facility Name *'),
            ),
            TextField(
              controller: capCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Capacity (tons) *'),
            ),
            TextField(
              controller: rateCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Rate / quintal / day (INR) *'),
            ),
            TextField(
              controller: locCtrl,
              decoration: const InputDecoration(labelText: 'Location *'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final double? cap = double.tryParse(capCtrl.text.trim());
              final double? rate = double.tryParse(rateCtrl.text.trim());
              if (nameCtrl.text.trim().isEmpty ||
                  locCtrl.text.trim().isEmpty ||
                  cap == null ||
                  cap <= 0 ||
                  rate == null ||
                  rate < 0) {
                return;
              }
              await widget.marketplaceRepository.createColdStorageListing(
                ColdStorageListing(
                  ownerId: uid,
                  facilityName: nameCtrl.text.trim(),
                  availableCapacityTons: cap,
                  ratePerQuintalDayPaise: (rate * 100).round(),
                  locationName: locCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Equipment & Cold Storage'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Agri Equipment'),
              Tab(text: 'Cold Storage'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: <Widget>[
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _addEquipmentDialog,
                        icon: const Icon(Icons.agriculture_rounded),
                        label: const Text('Add Equipment Listing'),
                      ),
                      const SizedBox(height: 12),
                      if (_equipment.isEmpty)
                        const Text('No local equipment listings yet.')
                      else
                        ..._equipment.map(
                          (EquipmentListing e) => Card(
                            child: ListTile(
                              title: Text('${e.equipmentName} (${e.category})'),
                              subtitle: Text(
                                '₹${(e.hourlyRatePaise / 100.0).toStringAsFixed(0)}/hr • ${e.locationName ?? 'Location unset'}',
                              ),
                              trailing: ActionChip(
                                label: Text(e.isAvailable ? 'Available' : 'Booked'),
                                onPressed: () async {
                                  await widget.marketplaceRepository
                                      .updateEquipmentListing(
                                    e.copyWith(isAvailable: !e.isAvailable),
                                  );
                                  await _load();
                                },
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _addStorageDialog,
                        icon: const Icon(Icons.ac_unit_rounded),
                        label: const Text('Add Cold Storage'),
                      ),
                      const SizedBox(height: 12),
                      if (_storages.isEmpty)
                        const Text(
                          'No live facility directory connected yet. Add local provider facilities or wait for Phase 11 OpenStreetMap/directory sync.',
                        )
                      else
                        ..._storages.map(
                          (ColdStorageListing s) => Card(
                            child: ListTile(
                              title: Text(s.facilityName),
                              subtitle: Text(
                                '${s.availableCapacityTons} tons • ₹${(s.ratePerQuintalDayPaise / 100.0).toStringAsFixed(0)}/qtl/day • ${s.locationName}',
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
  }
}
