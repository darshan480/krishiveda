import 'package:flutter/material.dart';

import '../../../../agents/specialized/finance_risk_agent.dart';
import '../../../../data/models/service_models.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Official Government Schemes (PM-KISAN, PMFBY, KCC) & Crop Insurance Tracker.
class SchemesAndInsuranceScreen extends StatefulWidget {
  const SchemesAndInsuranceScreen({
    super.key,
    required this.servicesRepository,
    required this.dashboardController,
  });

  final SqliteServicesRepository servicesRepository;
  final DashboardController dashboardController;

  @override
  State<SchemesAndInsuranceScreen> createState() =>
      _SchemesAndInsuranceScreenState();
}

class _SchemesAndInsuranceScreenState extends State<SchemesAndInsuranceScreen> {
  List<GovernmentScheme> _schemes = <GovernmentScheme>[];
  List<InsuranceRecord> _policies = <InsuranceRecord>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    setState(() => _loading = true);
    final List<GovernmentScheme> s =
        await widget.servicesRepository.listSchemes();
    final List<InsuranceRecord> p = uid == null
        ? <InsuranceRecord>[]
        : await widget.servicesRepository.listInsuranceByOwner(uid);
    if (!mounted) return;
    setState(() {
      _schemes = s;
      _policies = p;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Schemes & Crop Insurance')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(
                  'Verified Official Scheme References',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ..._schemes.map(
                  (GovernmentScheme s) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(s.summary),
                          if (s.eligibilityCriteria != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Eligibility: ${s.eligibilityCriteria}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          Text(
                            'Last verified: ${s.fetchedAt.toIso8601String().split('T').first}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'My Crop Insurance Policies (${_policies.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                if (_policies.isEmpty)
                  const Text('No insurance policies recorded locally yet.'),
              ],
            ),
    );
  }
}

/// Sustainability Dashboard displaying real recorded waste & equipment metrics.
class SustainabilityDashboardScreen extends StatefulWidget {
  const SustainabilityDashboardScreen({
    super.key,
    required this.servicesRepository,
    required this.dashboardController,
  });

  final SqliteServicesRepository servicesRepository;
  final DashboardController dashboardController;

  @override
  State<SustainabilityDashboardScreen> createState() =>
      _SustainabilityDashboardScreenState();
}

class _SustainabilityDashboardScreenState
    extends State<SustainabilityDashboardScreen> {
  SustainabilityMetricsSnapshot? _snapshot;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;
    final SustainabilityMetricsSnapshot snap =
        await widget.servicesRepository.computeSustainabilityMetrics(uid);
    if (!mounted) return;
    setState(() => _snapshot = snap);
  }

  @override
  Widget build(BuildContext context) {
    final SustainabilityMetricsSnapshot? s = _snapshot;
    return Scaffold(
      appBar: AppBar(title: const Text('Sustainability Impact Dashboard')),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.eco_outlined),
                    title: const Text('Recorded Recoverable Harvest Waste'),
                    trailing: Text(
                      '${s.recoverableWasteKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.verified_outlined),
                    title: const Text('Completed Recycled / Sold Waste'),
                    trailing: Text(
                      '${s.completedRecycledOrSoldWasteKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.pending_outlined),
                    title: const Text('Pending / Draft Waste Listings'),
                    trailing: Text(
                      '${s.pendingDraftWasteKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.currency_rupee_rounded),
                    title: const Text('Recorded Waste-to-Wealth Income'),
                    trailing: Text(
                      FarmFinanceCalculator.formatInr(s.recordedWasteIncomePaise),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Only verified local harvest, waste, and income records are counted. Carbon offsets are not fabricated without a verified methodology.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
    );
  }
}

/// Cached Mandi Prices & Offline Agricultural Knowledge Hub.
class MandiAndKnowledgeScreen extends StatefulWidget {
  const MandiAndKnowledgeScreen({
    super.key,
    required this.servicesRepository,
    this.initialTabIndex = 0,
  });

  final SqliteServicesRepository servicesRepository;
  final int initialTabIndex;

  @override
  State<MandiAndKnowledgeScreen> createState() =>
      _MandiAndKnowledgeScreenState();
}

class _MandiAndKnowledgeScreenState extends State<MandiAndKnowledgeScreen> {
  List<MandiPriceCache> _prices = <MandiPriceCache>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<MandiPriceCache> p =
        await widget.servicesRepository.listCachedMandiPrices();
    if (!mounted) return;
    setState(() => _prices = p);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mandi Prices & Knowledge Hub'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Mandi Cache'),
              Tab(text: 'Knowledge Hub'),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _prices.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No cached mandi prices stored locally. Live AGMARKNET/e-NAM API synchronization activates in Phase 11. Cached data is never labeled as live.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _prices.length,
                    itemBuilder: (_, int i) {
                      final MandiPriceCache m = _prices[i];
                      return Card(
                        child: ListTile(
                          title: Text('${m.commodity} — ${m.marketName}'),
                          subtitle: Text(
                            'Modal: ${FarmFinanceCalculator.formatInr(m.modalPricePaise)}/${m.unitName} • '
                            'Fetched: ${m.fetchedAt.toIso8601String().split('T').first} '
                            '${m.isStaleAt(DateTime.now().toUtc()) ? '(STALE)' : ''}',
                          ),
                        ),
                      );
                    },
                  ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: const <Widget>[
                Card(
                  child: ListTile(
                    title: Text('Crop Rotation (ICAR Principles)'),
                    subtitle: Text(
                      'Alternate cereals (Wheat, Maize) with nitrogen-fixing legumes (Soybean, Chickpea, Moong) to improve soil health and break pest cycles.',
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    title: Text('Waste-to-Wealth Composting (ICAR-IISS)'),
                    subtitle: Text(
                      'Convert clean crop residue into NADEP/vermicompost or biomass briquettes. Keep diseased or chemically contaminated residue out of animal feed.',
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    title: Text('Smart Drip Irrigation'),
                    subtitle: Text(
                      'Irrigate during early morning/evening to minimize evaporation, and pause irrigation when rainfall >= 10 mm or soil moisture >= 65%.',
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
