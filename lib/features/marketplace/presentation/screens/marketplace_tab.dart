import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../data/models/marketplace_models.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../ai_companion/presentation/orchestrator_controller.dart';
import '../../../home/presentation/dashboard_controller.dart';
import '../../../integrations/presentation/module_placeholder_screen.dart';
import '../../../services/presentation/screens/equipment_and_storage_screen.dart';
import '../../../services/presentation/screens/services_hub_screens.dart';
import 'produce_marketplace_screen.dart';
import 'worker_hiring_screen.dart';

/// Consolidated Marketplace tab containing only approved Market modules
/// (no duplicate Waste to Value or Agri Equipment primary cards):
/// - Agricultural Produce
/// - Buyer Requirements
/// - Live Mandi Prices
/// - Cold Storage Finder
/// - Worker Hiring
/// - My Transactions
class MarketplaceTab extends StatelessWidget {
  const MarketplaceTab({
    super.key,
    this.marketplaceRepository,
    this.servicesRepository,
    this.dashboardController,
    this.orchestratorController,
  });

  final SqliteMarketplaceRepository? marketplaceRepository;
  final SqliteServicesRepository? servicesRepository;
  final DashboardController? dashboardController;
  final OrchestratorController? orchestratorController;

  @override
  Widget build(BuildContext context) {
    final List<_MarketEntry> entries = <_MarketEntry>[
      _MarketEntry(
        title: 'Agricultural Produce',
        subtitle: 'List harvests and connect with regional buyers.',
        icon: Icons.shopping_basket_outlined,
        onTap: (marketplaceRepository != null && dashboardController != null)
            ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProduceMarketplaceScreen(
                      marketplaceRepository: marketplaceRepository!,
                      dashboardController: dashboardController!,
                    ),
                  ),
                )
            : null,
      ),
      _MarketEntry(
        title: 'Buyer Requirements',
        subtitle: 'Browse active commodity demand and match offers.',
        icon: Icons.assignment_outlined,
        onTap: (marketplaceRepository != null && dashboardController != null)
            ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProduceMarketplaceScreen(
                      marketplaceRepository: marketplaceRepository!,
                      dashboardController: dashboardController!,
                      initialTabIndex: 1,
                    ),
                  ),
                )
            : null,
      ),
      _MarketEntry(
        title: 'Live Mandi Prices',
        subtitle: 'Cached & official data.gov.in commodity rates.',
        icon: Icons.currency_rupee_rounded,
        onTap: servicesRepository != null
            ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MandiAndKnowledgeScreen(
                      servicesRepository: servicesRepository!,
                      initialTabIndex: 0,
                    ),
                  ),
                )
            : null,
      ),
      _MarketEntry(
        title: 'Cold Storage Finder',
        subtitle: 'Locate nearby temperature-controlled storage.',
        icon: Icons.ac_unit_rounded,
        onTap: (marketplaceRepository != null && dashboardController != null)
            ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EquipmentAndStorageScreen(
                      marketplaceRepository: marketplaceRepository!,
                      dashboardController: dashboardController!,
                      initialTabIndex: 1,
                    ),
                  ),
                )
            : null,
      ),
      _MarketEntry(
        title: 'Worker Hiring',
        subtitle: 'Discover farm workers and send hiring requests.',
        icon: Icons.badge_outlined,
        onTap: (marketplaceRepository != null && dashboardController != null)
            ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => WorkerHiringScreen(
                      marketplaceRepository: marketplaceRepository!,
                      dashboardController: dashboardController!,
                    ),
                  ),
                )
            : null,
      ),
      _MarketEntry(
        title: 'My Transactions',
        subtitle: 'View marketplace requests and approval statuses.',
        icon: Icons.receipt_long_outlined,
        onTap: (marketplaceRepository != null && dashboardController != null)
            ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _MyTransactionsScreen(
                      marketplaceRepository: marketplaceRepository!,
                      dashboardController: dashboardController!,
                    ),
                  ),
                )
            : null,
      ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int index) {
        final _MarketEntry item = entries[index];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.lightMint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(item.icon, color: AppColors.primaryGreen, size: 22),
            ),
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(item.subtitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: item.onTap ??
                () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ModulePlaceholderScreen(
                          title: item.title,
                          description: item.subtitle,
                          ownerLabel: 'Marketplace Module',
                          icon: item.icon,
                          offlineReady: true,
                        ),
                      ),
                    ),
          ),
        );
      },
    );
  }
}

class _MarketEntry {
  const _MarketEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;
}

class _MyTransactionsScreen extends StatefulWidget {
  const _MyTransactionsScreen({
    required this.marketplaceRepository,
    required this.dashboardController,
  });

  final SqliteMarketplaceRepository marketplaceRepository;
  final DashboardController dashboardController;

  @override
  State<_MyTransactionsScreen> createState() => _MyTransactionsScreenState();
}

class _MyTransactionsScreenState extends State<_MyTransactionsScreen> {
  List<MarketplaceRequest> _requests = <MarketplaceRequest>[];
  bool _loading = true;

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
    final List<MarketplaceRequest> list =
        await widget.marketplaceRepository.listMarketplaceRequestsByOwner(uid);
    if (!mounted) return;
    setState(() {
      _requests = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Transactions')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _requests.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No marketplace requests yet. Requests created for Produce, Waste to Value, or Equipment appear here. KRISHIVEDA does not process online payments.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _requests.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (BuildContext context, int i) {
                    final MarketplaceRequest req = _requests[i];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.lightMint,
                          child: Icon(
                            Icons.receipt_long_outlined,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        title: Text(
                          '${req.listingType.toUpperCase()} Request',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Qty: ${req.quantityKg ?? '--'} kg • Status: ${req.status}',
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
