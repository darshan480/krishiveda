import 'package:flutter/material.dart';

import '../../../../data/models/farm_model.dart';
import '../../../../data/models/supporting_models.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../ai_companion/presentation/orchestrator_controller.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Offline-first Waste to Value Marketplace screen backed by SQLite
/// `waste_listings` and `sync_queue_items`.
class WasteMarketplaceScreen extends StatefulWidget {
  const WasteMarketplaceScreen({
    super.key,
    required this.marketplaceRepository,
    required this.dashboardController,
    this.orchestratorController,
  });

  final SqliteMarketplaceRepository marketplaceRepository;
  final DashboardController dashboardController;
  final OrchestratorController? orchestratorController;

  @override
  State<WasteMarketplaceScreen> createState() => _WasteMarketplaceScreenState();
}

class _WasteMarketplaceScreenState extends State<WasteMarketplaceScreen> {
  static const List<String> _categories = <String>[
    'crop_residues',
    'fruit_vegetable_waste',
    'recoverable_spoiled_produce',
    'sugarcane_residues',
    'rice_husk',
    'wheat_straw',
    'maize_residues',
    'coconut_waste',
    'other_organic_waste',
  ];

  List<WasteListing> _items = <WasteListing>[];
  bool _loading = true;
  String _search = '';
  String _categoryFilter = 'all';
  String _statusFilter = 'all';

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
    final List<WasteListing> loaded =
        await widget.marketplaceRepository.listWasteListingsByOwner(
      uid,
      category: _categoryFilter,
      status: _statusFilter,
      query: _search,
    );
    if (!mounted) return;
    setState(() {
      _items = loaded;
      _loading = false;
    });
  }

  Future<void> _showCreateOrEditDialog({WasteListing? existing}) async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    final List<Farm> farms = widget.dashboardController.state.activeFarms;
    final TextEditingController titleCtrl =
        TextEditingController(text: existing?.title ?? '');
    final TextEditingController qtyCtrl = TextEditingController(
      text: existing?.quantityKg.toString() ?? '',
    );
    final TextEditingController priceCtrl = TextEditingController(
      text: existing != null && existing.pricePaise > 0
          ? (existing.pricePaise / 100.0).toStringAsFixed(2)
          : '',
    );
    final TextEditingController locCtrl = TextEditingController(
      text: existing?.locationName ??
          (farms.isNotEmpty ? farms.first.locationName : ''),
    );
    final TextEditingController descCtrl =
        TextEditingController(text: existing?.description ?? '');

    String wasteType = existing?.wasteType ?? _categories.first;
    if (!_categories.contains(wasteType)) wasteType = 'other_organic_waste';
    String pathway = existing?.reusePathway ?? 'composting';
    String contamination = existing?.contaminationStatus ?? 'clean';
    String status = existing?.status ?? 'pending_sync';

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, void Function(void Function()) setLocal) {
          return AlertDialog(
            title: Text(
              existing == null ? 'New Waste to Value Listing' : 'Edit Listing',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Waste Title *'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: wasteType,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .map(
                          (String c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(c.replaceAll('_', ' ')),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) {
                      if (v != null) setLocal(() => wasteType = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: pathway,
                    decoration: const InputDecoration(labelText: 'Reuse Pathway'),
                    items: const <String>[
                      'composting',
                      'biomass',
                      'biogas',
                      'industrial_recycling',
                      'resale',
                    ]
                        .map(
                          (String p) => DropdownMenuItem<String>(
                            value: p,
                            child: Text(p.replaceAll('_', ' ').toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) {
                      if (v != null) setLocal(() => pathway = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: contamination,
                    decoration:
                        const InputDecoration(labelText: 'Contamination Status'),
                    items: const <String>['clean', 'unknown', 'contaminated']
                        .map(
                          (String c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(c.toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) {
                      if (v != null) setLocal(() => contamination = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Quantity (kg) *'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: priceCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Expected Price (INR, optional)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: locCtrl,
                    decoration: const InputDecoration(labelText: 'Location'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const <String>[
                      'draft',
                      'pending_sync',
                      'reserved',
                      'completed',
                      'archived',
                    ]
                        .map(
                          (String s) => DropdownMenuItem<String>(
                            value: s,
                            child: Text(s.replaceAll('_', ' ').toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: (String? v) {
                      if (v != null) setLocal(() => status = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description'),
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
                  final double? qty = double.tryParse(qtyCtrl.text.trim());
                  if (qty == null || qty <= 0) return;
                  final double? priceInr = double.tryParse(priceCtrl.text.trim());
                  final int pricePaise =
                      priceInr != null && priceInr >= 0 ? (priceInr * 100).round() : 0;
                  if (existing == null) {
                    await widget.marketplaceRepository.createWasteListing(
                      WasteListing(
                        ownerId: uid,
                        farmId: farms.isNotEmpty ? farms.first.id : null,
                        title: titleCtrl.text.trim().isEmpty
                            ? wasteType
                            : titleCtrl.text.trim(),
                        wasteType: wasteType,
                        reusePathway: pathway,
                        quantityKg: qty,
                        recoverableQuantity: qty,
                        contaminationStatus: contamination,
                        pricePaise: pricePaise,
                        locationName: locCtrl.text.trim().isEmpty
                            ? null
                            : locCtrl.text.trim(),
                        description: descCtrl.text.trim().isEmpty
                            ? null
                            : descCtrl.text.trim(),
                        status: status,
                      ),
                    );
                  } else {
                    await widget.marketplaceRepository.updateWasteListing(
                      existing.copyWith(
                        title: titleCtrl.text.trim(),
                        wasteType: wasteType,
                        reusePathway: pathway,
                        quantityKg: qty,
                        recoverableQuantity: qty,
                        contaminationStatus: contamination,
                        pricePaise: pricePaise,
                        locationName: locCtrl.text.trim(),
                        description: descCtrl.text.trim(),
                        status: status,
                      ),
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Waste to Value')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateOrEditDialog(),
        icon: const Icon(Icons.recycling_rounded),
        label: const Text('Add Waste Listing'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: <Widget>[
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search waste listings or location...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (String v) {
                    _search = v;
                    _load();
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _categoryFilter,
                        isDense: true,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: <DropdownMenuItem<String>>[
                          const DropdownMenuItem<String>(
                            value: 'all',
                            child: Text(
                              'All Categories',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ..._categories.map(
                            (String c) => DropdownMenuItem<String>(
                              value: c,
                              child: Text(
                                c.replaceAll('_', ' '),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (String? v) {
                          if (v != null) {
                            _categoryFilter = v;
                            _load();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _statusFilter,
                        isDense: true,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: const <String>[
                          'all',
                          'draft',
                          'pending_sync',
                          'completed',
                          'archived',
                        ]
                            .map(
                              (String s) => DropdownMenuItem<String>(
                                value: s,
                                child: Text(
                                  s.replaceAll('_', ' '),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (String? v) {
                          if (v != null) {
                            _statusFilter = v;
                            _load();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No local Waste to Value listings yet. Tap "Add Waste Listing" or ask KRISHI AI to generate a draft from your harvest waste.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: _items.length,
                        itemBuilder: (BuildContext context, int i) {
                          final WasteListing w = _items[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: const Icon(Icons.recycling_rounded),
                              title: Text(
                                w.title ?? w.wasteType.replaceAll('_', ' '),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${w.quantityKg.toStringAsFixed(1)} ${w.unitName} • ${w.reusePathway} • '
                                'Contamination: ${w.contaminationStatus} • '
                                '${w.pricePaise > 0 ? '₹${(w.pricePaise / 100.0).toStringAsFixed(0)}' : 'Price unset'}',
                              ),
                              trailing: Chip(label: Text(w.status)),
                              onTap: () => _showCreateOrEditDialog(existing: w),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
