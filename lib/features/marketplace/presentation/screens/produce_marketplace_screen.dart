import 'package:flutter/material.dart';

import '../../../../agents/specialized/market_trade_agent.dart';
import '../../../../data/models/farm_model.dart';
import '../../../../data/models/marketplace_models.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Offline-first Agricultural Produce Marketplace, Buyer Requirements, and
/// transparent Buyer-Seller Matching.
class ProduceMarketplaceScreen extends StatefulWidget {
  const ProduceMarketplaceScreen({
    super.key,
    required this.marketplaceRepository,
    required this.dashboardController,
    this.initialTabIndex = 0,
  });

  final SqliteMarketplaceRepository marketplaceRepository;
  final DashboardController dashboardController;
  final int initialTabIndex;

  @override
  State<ProduceMarketplaceScreen> createState() =>
      _ProduceMarketplaceScreenState();
}

class _ProduceMarketplaceScreenState extends State<ProduceMarketplaceScreen> {
  List<ProduceListing> _listings = <ProduceListing>[];
  List<BuyerRequirement> _requirements = <BuyerRequirement>[];
  bool _loading = true;
  String _search = '';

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
    final List<ProduceListing> l = await widget.marketplaceRepository
        .listProduceListingsByOwner(uid, query: _search);
    final List<BuyerRequirement> r =
        await widget.marketplaceRepository.listBuyerRequirementsByOwner(uid);
    if (!mounted) return;
    setState(() {
      _listings = l;
      _requirements = r;
      _loading = false;
    });
  }

  Future<void> _addProduceDialog() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    final List<Farm> farms = widget.dashboardController.state.activeFarms;
    final TextEditingController cropCtrl = TextEditingController();
    final TextEditingController varietyCtrl = TextEditingController();
    final TextEditingController qtyCtrl = TextEditingController();
    final TextEditingController priceCtrl = TextEditingController();
    final TextEditingController locCtrl = TextEditingController(
      text: farms.isNotEmpty ? farms.first.locationName : '',
    );

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Add Produce Listing'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: cropCtrl,
                decoration: const InputDecoration(labelText: 'Crop Name *'),
              ),
              TextField(
                controller: varietyCtrl,
                decoration: const InputDecoration(labelText: 'Variety'),
              ),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity (kg) *'),
              ),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Price per kg (INR) *'),
              ),
              TextField(
                controller: locCtrl,
                decoration: const InputDecoration(labelText: 'Location'),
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
              final double? priceInr = double.tryParse(priceCtrl.text.trim());
              if (cropCtrl.text.trim().isEmpty ||
                  qty == null ||
                  qty <= 0 ||
                  priceInr == null ||
                  priceInr < 0) {
                return;
              }
              await widget.marketplaceRepository.createProduceListing(
                ProduceListing(
                  ownerId: uid,
                  farmId: farms.isNotEmpty ? farms.first.id : null,
                  cropName: cropCtrl.text.trim(),
                  variety: varietyCtrl.text.trim().isEmpty
                      ? null
                      : varietyCtrl.text.trim(),
                  quantityKg: qty,
                  pricePerKgPaise: (priceInr * 100).round(),
                  locationName: locCtrl.text.trim().isEmpty
                      ? null
                      : locCtrl.text.trim(),
                  status: 'pending_sync',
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

  Future<void> _addRequirementDialog() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    final TextEditingController cropCtrl = TextEditingController();
    final TextEditingController qtyCtrl = TextEditingController();
    final TextEditingController maxPriceCtrl = TextEditingController();
    final TextEditingController locCtrl = TextEditingController();

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Add Buyer Requirement'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: cropCtrl,
                decoration: const InputDecoration(labelText: 'Required Crop *'),
              ),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Required Quantity (kg) *'),
              ),
              TextField(
                controller: maxPriceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Max Price / kg (INR, optional)',
                ),
              ),
              TextField(
                controller: locCtrl,
                decoration: const InputDecoration(labelText: 'Preferred Location'),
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
              if (cropCtrl.text.trim().isEmpty || qty == null || qty <= 0) {
                return;
              }
              final double? maxInr = double.tryParse(maxPriceCtrl.text.trim());
              await widget.marketplaceRepository.createBuyerRequirement(
                BuyerRequirement(
                  ownerId: uid,
                  commodityName: cropCtrl.text.trim(),
                  quantityKg: qty,
                  maxPricePerKgPaise:
                      maxInr != null ? (maxInr * 100).round() : null,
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

  @override
  Widget build(BuildContext context) {
    final MarketTradeAgent agent = MarketTradeAgent();
    final List<BuyerMatchCandidate> candidates = _requirements
        .map(
          (BuyerRequirement r) => BuyerMatchCandidate(
            buyerName: 'Requirement (${r.commodityName})',
            commodityName: r.commodityName,
            requiredQuantityKg: r.quantityKg,
            maxPricePerKgPaise: r.maxPricePerKgPaise,
            locationName: r.locationName,
          ),
        )
        .toList();

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Produce Marketplace'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Listings'),
              Tab(text: 'Buyers'),
              Tab(text: 'Matches'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addProduceDialog,
          icon: const Icon(Icons.add_business_outlined),
          label: const Text('Add Produce'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Search produce or location...',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                          onChanged: (String v) {
                            _search = v;
                            _load();
                          },
                        ),
                      ),
                      Expanded(
                        child: _listings.isEmpty
                            ? const Center(child: Text('No produce listings yet.'))
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                                itemCount: _listings.length,
                                itemBuilder: (_, int i) {
                                  final ProduceListing p = _listings[i];
                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    child: ListTile(
                                      title: Text(
                                        '${p.cropName}${p.variety != null ? ' (${p.variety})' : ''}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${p.quantityKg.toStringAsFixed(1)} ${p.unitName} • ₹${(p.pricePerKgPaise / 100.0).toStringAsFixed(2)}/kg',
                                      ),
                                      trailing: Chip(label: Text(p.status)),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      FilledButton.tonalIcon(
                        onPressed: _addRequirementDialog,
                        icon: const Icon(Icons.post_add_rounded),
                        label: const Text('Add Buyer Requirement'),
                      ),
                      const SizedBox(height: 12),
                      if (_requirements.isEmpty)
                        const Text(
                          'No local buyer requirements recorded. Cross-account discovery activates with Phase 11 cloud sync.',
                        )
                      else
                        ..._requirements.map(
                          (BuyerRequirement r) => Card(
                            child: ListTile(
                              title: Text(r.commodityName),
                              subtitle: Text(
                                'Needs ${r.quantityKg.toStringAsFixed(1)} kg • ${r.locationName ?? 'Any location'}',
                              ),
                              trailing: Chip(label: Text(r.status)),
                            ),
                          ),
                        ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: _listings.isEmpty || candidates.isEmpty
                        ? const <Widget>[
                            Text(
                              'Add at least one produce listing and one buyer requirement to compute transparent commodity, quantity, and location matches.',
                            ),
                          ]
                        : _listings.map((ProduceListing p) {
                            final List<BuyerMatchCandidate> m = agent.matchBuyers(
                              candidates: candidates,
                              commodityName: p.cropName,
                              availableKg: p.quantityKg,
                              farmerLocation: p.locationName,
                            );
                            return Card(
                              child: ListTile(
                                title: Text('${p.cropName} (${p.quantityKg} kg)'),
                                subtitle: Text(
                                  m.isEmpty
                                      ? 'No matching buyer requirements found.'
                                      : 'Matched ${m.length} buyer(s): ${m.map((e) => e.buyerName).join(', ')}',
                                ),
                              ),
                            );
                          }).toList(),
                  ),
                ],
              ),
      ),
    );
  }
}
