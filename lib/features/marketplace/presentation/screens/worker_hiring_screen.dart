import 'package:flutter/material.dart';

import '../../../../core/database/database_constants.dart';
import '../../../../core/database/sqlite_database_service.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/models/marketplace_models.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';

/// Genuine Worker Hiring & Discovery screen backed by SQLite `worker_profiles`,
/// `users`, and `marketplace_requests` (`listing_type = 'worker_hiring'`).
/// Never fabricates worker listings when none exist.
class WorkerHiringScreen extends StatefulWidget {
  const WorkerHiringScreen({
    super.key,
    required this.marketplaceRepository,
    required this.dashboardController,
    this.databaseService,
  });

  final SqliteMarketplaceRepository marketplaceRepository;
  final DashboardController dashboardController;
  final SqliteDatabaseService? databaseService;

  @override
  State<WorkerHiringScreen> createState() => _WorkerHiringScreenState();
}

class _WorkerHiringScreenState extends State<WorkerHiringScreen> {
  List<_WorkerCandidate> _workers = <_WorkerCandidate>[];
  List<MarketplaceRequest> _requests = <MarketplaceRequest>[];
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
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);

    final SqliteDatabaseService dbSvc =
        widget.databaseService ?? SqliteDatabaseService.instance;
    final db = await dbSvc.database;

    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT wp.*, u.full_name, u.district, u.state
      FROM ${DbTables.workerProfiles} wp
      INNER JOIN ${DbTables.users} u ON u.id = wp.user_id
      WHERE wp.is_deleted = 0
      ORDER BY wp.is_available DESC, wp.updated_at DESC
    ''');

    final List<_WorkerCandidate> parsed = rows
        .map(
          (Map<String, Object?> r) => _WorkerCandidate(
            profile: WorkerProfile.fromMap(r),
            fullName: (r['full_name'] as String?) ?? 'Farm Worker',
            locationLabel: <String?>[
              r['preferred_location'] as String?,
              r['district'] as String?,
              r['state'] as String?,
            ].where((String? s) => s != null && s.trim().isNotEmpty).join(', '),
          ),
        )
        .toList();

    final List<MarketplaceRequest> allReqs =
        await widget.marketplaceRepository.listMarketplaceRequestsByOwner(uid);
    final List<MarketplaceRequest> hireReqs = allReqs
        .where((MarketplaceRequest r) => r.listingType == 'worker_hiring')
        .toList();

    if (!mounted) return;
    setState(() {
      _workers = parsed;
      _requests = hireReqs;
      _loading = false;
    });
  }

  Future<void> _sendHireRequest(_WorkerCandidate worker) async {
    final String? uid =
        widget.dashboardController.authController.state.activeUserId;
    if (uid == null) return;

    final TextEditingController wageCtrl = TextEditingController(
      text: worker.profile.dailyWagePaise != null
          ? (worker.profile.dailyWagePaise! / 100).toStringAsFixed(0)
          : '',
    );
    final TextEditingController noteCtrl = TextEditingController();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Hire ${worker.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: wageCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Offered Daily Wage (INR)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Work Details / Dates',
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
            child: const Text('Send Request'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final double? rupees = double.tryParse(wageCtrl.text.trim());
    final int? paise = rupees != null ? (rupees * 100).round() : null;

    await widget.marketplaceRepository.createMarketplaceRequest(
      MarketplaceRequest(
        ownerId: worker.profile.ownerId,
        listingType: 'worker_hiring',
        listingId: worker.profile.id,
        requesterId: uid,
        offeredAmountPaise: paise,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Hiring request saved for ${worker.fullName}.')),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final List<_WorkerCandidate> filtered = _workers.where((_WorkerCandidate w) {
      if (_search.trim().isEmpty) return true;
      final String q = _search.trim().toLowerCase();
      return w.fullName.toLowerCase().contains(q) ||
          (w.profile.skillsSummary ?? '').toLowerCase().contains(q) ||
          w.locationLabel.toLowerCase().contains(q);
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Worker Hiring'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Available Workers'),
              Tab(text: 'Hiring Requests'),
            ],
          ),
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
                            hintText: 'Search by skill, name, or location...',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                          onChanged: (String v) => setState(() => _search = v),
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'No worker profiles found locally yet. Users with the Farm Worker role appear here when registered or synced.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (BuildContext context, int i) {
                                  final _WorkerCandidate w = filtered[i];
                                  final String wage = w.profile.dailyWagePaise !=
                                          null
                                      ? '₹${(w.profile.dailyWagePaise! / 100).toStringAsFixed(0)}/day'
                                      : 'Wage negotiable';
                                  return Card(
                                    child: ListTile(
                                      leading: const CircleAvatar(
                                        backgroundColor: AppColors.lightMint,
                                        child: Icon(
                                          Icons.engineering_outlined,
                                          color: AppColors.primaryGreen,
                                        ),
                                      ),
                                      title: Text(
                                        w.fullName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${w.profile.skillsSummary ?? 'General farm work'} • $wage'
                                        '${w.locationLabel.isNotEmpty ? ' • ${w.locationLabel}' : ''}',
                                      ),
                                      trailing: FilledButton(
                                        onPressed: w.profile.isAvailable
                                            ? () => _sendHireRequest(w)
                                            : null,
                                        child: Text(
                                          w.profile.isAvailable
                                              ? 'Hire'
                                              : 'Busy',
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                  _requests.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No worker hiring requests yet.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _requests.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (BuildContext context, int i) {
                            final MarketplaceRequest req = _requests[i];
                            final String offered = req.offeredAmountPaise != null
                                ? '₹${(req.offeredAmountPaise! / 100).toStringAsFixed(0)}/day'
                                : 'Negotiable';
                            return Card(
                              child: ListTile(
                                title: Text(
                                  'Hiring Request • $offered',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  'Status: ${req.status}',
                                ),
                              ),
                            );
                          },
                        ),
                ],
              ),
      ),
    );
  }
}

class _WorkerCandidate {
  const _WorkerCandidate({
    required this.profile,
    required this.fullName,
    required this.locationLabel,
  });

  final WorkerProfile profile;
  final String fullName;
  final String locationLabel;
}
