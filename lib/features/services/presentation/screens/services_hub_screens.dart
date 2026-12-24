import 'package:flutter/material.dart';

import '../../../../agents/specialized/finance_risk_agent.dart';
import '../../../../core/services/government_scheme_service.dart';
import '../../../../core/services/mandi_csv_parser.dart';
import '../../../../core/services/mandi_price_provider.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/models/service_models.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Official Government Schemes & Crop Insurance Tracker with dynamic sync
/// and profile-based eligibility classification.
class SchemesAndInsuranceScreen extends StatefulWidget {
  const SchemesAndInsuranceScreen({
    super.key,
    required this.servicesRepository,
    required this.dashboardController,
    this.schemeService,
    this.initialSchemeCode,
  });

  final SqliteServicesRepository servicesRepository;
  final DashboardController dashboardController;
  final GovernmentSchemeService? schemeService;
  final String? initialSchemeCode;

  @override
  State<SchemesAndInsuranceScreen> createState() =>
      _SchemesAndInsuranceScreenState();
}

class _SchemesAndInsuranceScreenState extends State<SchemesAndInsuranceScreen> {
  late final GovernmentSchemeService _schemeService;
  List<GovernmentScheme> _schemes = <GovernmentScheme>[];
  List<InsuranceRecord> _policies = <InsuranceRecord>[];
  List<Map<String, String>> _pibUpdates = <Map<String, String>>[];
  bool _loading = true;
  bool _syncing = false;
  bool _pibLive = false;
  String? _statusMessage;
  bool _openedInitialScheme = false;

  @override
  void initState() {
    super.initState();
    _schemeService = widget.schemeService ??
        GovernmentSchemeService(servicesRepository: widget.servicesRepository);
    _load();
  }

  Future<void> _load({bool forceSync = false}) async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (mounted) {
      setState(() {
        _loading = _schemes.isEmpty;
        _syncing = forceSync;
      });
    }

    final List<GovernmentScheme> cached =
        await widget.servicesRepository.listSchemes();
    final List<InsuranceRecord> p = uid == null
        ? <InsuranceRecord>[]
        : await widget.servicesRepository.listInsuranceByOwner(uid);
    if (mounted) {
      setState(() {
        _schemes = cached;
        _policies = p;
        _loading = false;
      });
      _maybeOpenInitialScheme();
    }

    final String? stateName = widget.dashboardController.state.activeFarms.isNotEmpty
        ? widget.dashboardController.state.activeFarms.first.state
        : widget.dashboardController.authController.state.localUser?.state;
    final SchemeFetchResult syncRes = forceSync
        ? await _schemeService.fetchAndSyncSchemes(state: stateName, ownerId: uid)
        : (await _schemeService.runDailyCheckIfDue(
              ownerId: uid ?? 'local',
              state: stateName,
            ) ??
            SchemeFetchResult(success: false, schemes: cached));

    if (!mounted) return;
    setState(() {
      if (syncRes.schemes.isNotEmpty) _schemes = syncRes.schemes;
      _pibUpdates = syncRes.pibUpdates;
      _pibLive = syncRes.pibLive;
      _statusMessage = syncRes.message;
      _syncing = false;
    });
    _maybeOpenInitialScheme();
  }

  void _maybeOpenInitialScheme() {
    if (_openedInitialScheme || widget.initialSchemeCode == null) return;
    final String target = widget.initialSchemeCode!.trim().toLowerCase();
    for (final GovernmentScheme s in _schemes) {
      if (s.schemeCode.toLowerCase() == target ||
          s.title.toLowerCase().contains(target)) {
        _openedInitialScheme = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showSchemeDetails(s);
        });
        break;
      }
    }
  }

  void _showSchemeDetails(GovernmentScheme s) {
    final SchemeEligibilityStatus elig = _schemeService.evaluateEligibility(
      scheme: s,
      user: widget.dashboardController.authController.state.localUser,
      farms: widget.dashboardController.state.activeFarms,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          builder: (_, ScrollController ctrl) => ListView(
            controller: ctrl,
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Text(
                s.title,
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  Chip(label: Text(s.centralOrState.toUpperCase())),
                  Chip(label: Text('Eligibility: ${elig.label}')),
                ],
              ),
              const SizedBox(height: 10),
              Text(s.summary),
              if (s.department != null) ...<Widget>[
                const SizedBox(height: 10),
                Text('Department: ${s.department}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
              if (s.benefitSummary != null) ...<Widget>[
                const SizedBox(height: 10),
                Text('Benefits: ${s.benefitSummary}'),
              ],
              if (s.eligibilityCriteria != null) ...<Widget>[
                const SizedBox(height: 10),
                Text('Eligibility Criteria: ${s.eligibilityCriteria}'),
              ],
              if (s.requiredDocuments != null) ...<Widget>[
                const SizedBox(height: 10),
                Text('Required Documents: ${s.requiredDocuments}'),
              ],
              if (s.applicationProcess != null) ...<Widget>[
                const SizedBox(height: 10),
                Text('How to Apply: ${s.applicationProcess}'),
              ],
              if (s.applicationDeadline != null) ...<Widget>[
                const SizedBox(height: 10),
                Text('Deadline / Window: ${s.applicationDeadline}'),
              ],
              if (s.officialApplicationUrl != null) ...<Widget>[
                const SizedBox(height: 10),
                SelectableText(
                  'Official Application Portal: ${s.officialApplicationUrl}',
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                'Note: Eligibility check is advisory only and never guarantees approval. Verify on the official portal.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schemes & Crop Insurance'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Sync Official Schemes',
            onPressed: _syncing ? null : () => _load(forceSync: true),
            icon: _syncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _pibLive
                            ? 'Official Schemes (PIB Live Verified)'
                            : 'Official Scheme References (Cached)',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                if (_statusMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Text(
                      _statusMessage!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 8),
                ..._schemes.map(
                  (GovernmentScheme s) {
                    final SchemeEligibilityStatus elig =
                        _schemeService.evaluateEligibility(
                      scheme: s,
                      user: widget.dashboardController.authController.state.localUser,
                      farms: widget.dashboardController.state.activeFarms,
                    );
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () => _showSchemeDetails(s),
                        borderRadius: BorderRadius.circular(AppRadii.md),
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
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: <Widget>[
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(elig.label,
                                        style: const TextStyle(fontSize: 11)),
                                  ),
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(
                                      s.lastVerifiedDate != null
                                          ? 'Verified: ${s.lastVerifiedDate}'
                                          : 'Cached: ${s.fetchedAt.toIso8601String().split('T').first}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                if (_pibUpdates.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    'Latest PIB Agriculture Updates (${_pibUpdates.length})',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ..._pibUpdates.take(4).map(
                        (Map<String, String> u) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(u['title'] ?? ''),
                            subtitle: Text(u['publication_date'] ?? ''),
                          ),
                        ),
                      ),
                ],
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

/// AGMARKNET Mandi Prices, Price Alerts & Offline Agricultural Knowledge Hub.
class MandiAndKnowledgeScreen extends StatefulWidget {
  const MandiAndKnowledgeScreen({
    super.key,
    required this.servicesRepository,
    this.initialTabIndex = 0,
    this.mandiProvider,
    this.initialCommodity,
    this.ownerId,
    this.defaultState,
    this.defaultDistrict,
  });

  final SqliteServicesRepository servicesRepository;
  final int initialTabIndex;
  final DataGovMandiPriceProvider? mandiProvider;
  final String? initialCommodity;
  final String? ownerId;
  final String? defaultState;
  final String? defaultDistrict;

  @override
  State<MandiAndKnowledgeScreen> createState() =>
      _MandiAndKnowledgeScreenState();
}

class _MandiAndKnowledgeScreenState extends State<MandiAndKnowledgeScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final DataGovMandiPriceProvider _mandiProvider;
  List<MandiPriceCache> _prices = <MandiPriceCache>[];
  final Map<String, double?> _changePctById = <String, double?>{};
  bool _loading = true;
  bool _syncing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _mandiProvider = widget.mandiProvider ??
        DataGovMandiPriceProvider(servicesRepository: widget.servicesRepository);
    if (widget.initialCommodity != null &&
        widget.initialCommodity!.trim().isNotEmpty) {
      _searchController.text = widget.initialCommodity!.trim();
    }
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final List<MandiPriceCache> p = await widget.servicesRepository
        .listCachedMandiPrices(query: _searchController.text);
    _changePctById.clear();
    for (final MandiPriceCache item in p) {
      final List<MandiPriceCache> hist =
          await widget.servicesRepository.listHistoricalMandiPrices(
        commodity: item.commodity,
        marketName: item.marketName,
      );
      _changePctById[item.id] =
          widget.servicesRepository.computeMandiPriceChangePct(item, hist);
    }
    if (!mounted) return;
    setState(() {
      _prices = p;
      _loading = false;
    });
  }

  Future<void> _syncLive() async {
    setState(() => _syncing = true);
    final MandiFetchResult res = await _mandiProvider.fetchPrices(
      commodity: _searchController.text.trim().isEmpty
          ? null
          : _searchController.text.trim(),
      state: widget.defaultState,
      district: widget.defaultDistrict,
      ownerId: widget.ownerId,
    );
    if (!mounted) return;
    setState(() {
      _syncing = false;
      _statusMessage = res.message;
    });
    await _load();
  }

  Future<void> _showImportCsvDialog() async {
    final TextEditingController csvCtrl = TextEditingController();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Import Official AGMARKNET CSV'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Paste official CSV exported from data.gov.in or agmarknet.gov.in. '
              'Imported records are labeled as CSV Import (not live).',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: csvCtrl,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText:
                    'State,District,Market,Commodity,Variety,Grade,Arrival_Date,Min_x0020_Price,Max_x0020_Price,Modal_x0020_Price',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Import CSV'),
          ),
        ],
      ),
    );
    if (confirmed == true && csvCtrl.text.trim().isNotEmpty) {
      final List<MandiPriceCache> parsed = MandiCsvParser.parse(csvCtrl.text);
      if (parsed.isEmpty) {
        if (mounted) {
          setState(() => _statusMessage = 'No valid AGMARKNET CSV rows found.');
        }
        return;
      }
      await widget.servicesRepository.upsertMandiPrices(parsed);
      if (mounted) {
        setState(
          () => _statusMessage =
              'Imported ${parsed.length} official CSV record(s) locally (labeled CSV Import).',
        );
      }
      await _load();
    }
  }

  Future<void> _showCreateAlertDialog() async {
    if (widget.ownerId == null || widget.ownerId!.isEmpty) return;
    final TextEditingController commCtrl =
        TextEditingController(text: _searchController.text.trim());
    final TextEditingController mktCtrl = TextEditingController();
    final TextEditingController priceCtrl = TextEditingController();
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Create Mandi Price Alert'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: commCtrl,
              decoration: const InputDecoration(labelText: 'Commodity (e.g. Tomato)'),
            ),
            TextField(
              controller: mktCtrl,
              decoration: const InputDecoration(labelText: 'Market (optional)'),
            ),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Target Modal Price (INR/quintal)',
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save Alert'),
          ),
        ],
      ),
    );
    if (saved == true && commCtrl.text.trim().isNotEmpty) {
      final double? inr = double.tryParse(priceCtrl.text.trim());
      await widget.servicesRepository.createMandiPriceAlert(
        MandiPriceAlert(
          ownerId: widget.ownerId!,
          commodity: commCtrl.text.trim(),
          marketName: mktCtrl.text.trim().isEmpty ? null : mktCtrl.text.trim(),
          targetPricePaise: inr == null ? null : (inr * 100).round(),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Price alert saved for daily AGMARKNET monitoring.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mandi Prices & Knowledge Hub'),
          actions: <Widget>[
            IconButton(
              tooltip: 'Import Official CSV',
              onPressed: _showImportCsvDialog,
              icon: const Icon(Icons.upload_file_outlined),
            ),
            if (widget.ownerId != null)
              IconButton(
                tooltip: 'Create Price Alert',
                onPressed: _showCreateAlertDialog,
                icon: const Icon(Icons.add_alert_outlined),
              ),
            IconButton(
              tooltip: 'Fetch AGMARKNET Prices',
              onPressed: _syncing ? null : _syncLive,
              icon: _syncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Mandi Prices'),
              Tab(text: 'Knowledge Hub'),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Filter by commodity, market, or district',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: _load,
                      ),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => _load(),
                  ),
                ),
                if (_statusMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Text(
                      _statusMessage!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _prices.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'No mandi prices cached locally. Tap refresh with DATA_GOV_API_KEY configured in backend/.env to fetch official AGMARKNET daily records.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _prices.length,
                              itemBuilder: (_, int i) {
                                final MandiPriceCache m = _prices[i];
                                final double? pct = _changePctById[m.id];
                                final String changeText = pct == null
                                    ? ''
                                    : ' • ${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%';
                                final String sourceTag = m.isManualImport
                                    ? ' (CSV IMPORT - NOT LIVE)'
                                    : (m.sourceLabel == 'agmarknet_sample'
                                        ? ' (AGMARKNET Sample)'
                                        : (m.isStaleAt(DateTime.now().toUtc()) ? ' (CACHED)' : ''));
                                return Card(
                                  child: ListTile(
                                    title: Text(
                                      '${m.commodity}${m.variety != null ? ' (${m.variety})' : ''} — ${m.marketName}',
                                    ),
                                    subtitle: Text(
                                      'Modal: ${FarmFinanceCalculator.formatInr(m.modalPricePaise)}/${m.unitName} '
                                      '(Min ${FarmFinanceCalculator.formatInr(m.minPricePaise)} / Max ${FarmFinanceCalculator.formatInr(m.maxPricePaise)})$changeText\n'
                                      '${m.district ?? ''}${m.state != null ? ', ${m.state}' : ''} • Reported: ${m.reportedDate ?? m.fetchedAt.toIso8601String().split('T').first}'
                                      '$sourceTag',
                                    ),
                                  ),
                                );
                              },
                            ),
                ),
              ],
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
