import 'package:flutter/material.dart';

import '../../../../data/repositories/repository_contracts.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../ai_companion/presentation/orchestrator_controller.dart';
import '../../../ai_companion/presentation/screens/agent_activity_history_screen.dart';
import '../../../community/data/community_repository.dart';
import '../../../community/presentation/screens/community_screen.dart';
import '../../../crop/presentation/screens/crop_disease_detection_screen.dart';
import '../../../crop/presentation/screens/my_crops_screen.dart';
import '../../../farm/presentation/screens/water_irrigation_screen.dart';
import '../../../integrations/presentation/module_placeholder_screen.dart';
import '../../../marketplace/presentation/screens/waste_marketplace_screen.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../../../services/presentation/screens/equipment_and_storage_screen.dart';
import '../../../services/presentation/screens/finance_loans_screen.dart';
import '../../../services/presentation/screens/services_hub_screens.dart';
import '../../../tasks/presentation/screens/farming_tasks_screen.dart';
import '../dashboard_controller.dart';

/// Quick service definition routing either to a live local screen/tab or a
/// teammate integration placeholder.
class QuickServiceItem {
  const QuickServiceItem({
    required this.title,
    required this.icon,
    required this.ownerLabel,
    required this.description,
    this.offlineReady = true,
    this.onTapOverride,
  });

  final String title;
  final IconData icon;
  final String ownerLabel;
  final String description;
  final bool offlineReady;
  final VoidCallback? onTapOverride;
}

/// 15 Quick Services grid connecting live local modules and teammate
/// integration entry points.
class QuickServicesSection extends StatelessWidget {
  const QuickServicesSection({
    super.key,
    required this.dashboardController,
    required this.onOpenMyFarmTab,
    required this.onOpenAiTab,
    required this.onOpenMarketplaceTab,
    this.profileController,
    this.orchestratorController,
    this.marketplaceRepository,
    this.financeRepository,
    this.servicesRepository,
    this.communityRepository,
  });

  final DashboardController dashboardController;
  final VoidCallback onOpenMyFarmTab;
  final VoidCallback onOpenAiTab;
  final VoidCallback onOpenMarketplaceTab;
  final ProfileController? profileController;
  final OrchestratorController? orchestratorController;
  final SqliteMarketplaceRepository? marketplaceRepository;
  final FinanceRepository? financeRepository;
  final SqliteServicesRepository? servicesRepository;
  final SqliteCommunityRepository? communityRepository;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final DashboardState dashState = dashboardController.state;

    final List<QuickServiceItem> services = <QuickServiceItem>[
      QuickServiceItem(
        title: 'My Crop Management',
        icon: Icons.grass_rounded,
        ownerLabel: 'Local SQLite (${dashState.crops.length} records)',
        description:
            'Track active crops, varieties, sowing dates, and growth stages per plot.',
        onTapOverride: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                MyCropsScreen(dashboardController: dashboardController),
          ),
        ),
      ),
      QuickServiceItem(
        title: 'Crop Disease Detection',
        icon: Icons.biotech_outlined,
        ownerLabel: 'Offline TFLite (PlantVillage 38 classes)',
        description:
            'On-device TensorFlow Lite leaf disease screening and treatment guidance.',
        onTapOverride: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CropDiseaseDetectionScreen(
              dashboardController: dashboardController,
            ),
          ),
        ),
      ),
      QuickServiceItem(
        title: 'Waste-to-Wealth',
        icon: Icons.recycling_rounded,
        ownerLabel: 'Local SQLite + Resource Agent',
        description:
            'Convert crop residue and spoiled produce into compost, biomass, or biogas.',
        onTapOverride: marketplaceRepository == null
            ? onOpenMarketplaceTab
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => WasteMarketplaceScreen(
                      marketplaceRepository: marketplaceRepository!,
                      dashboardController: dashboardController,
                      orchestratorController: orchestratorController,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Live Mandi Prices',
        icon: Icons.currency_rupee_rounded,
        ownerLabel: 'Cached + data.gov.in Provider',
        description:
            'Cached and live regional mandi commodity pricing with stale indicators.',
        offlineReady: true,
        onTapOverride: servicesRepository == null
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MandiAndKnowledgeScreen(
                      servicesRepository: servicesRepository!,
                      initialTabIndex: 0,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Smart Irrigation',
        icon: Icons.water_drop_outlined,
        ownerLabel: 'Water & Weather Agent',
        description:
            'Soil and forecast-aware irrigation schedules and water conservation.',
        onTapOverride: dashState.activeFarms.isEmpty
            ? onOpenMyFarmTab
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => WaterIrrigationScreen(
                      dashboardController: dashboardController,
                      farm: dashState.activeFarms.first,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Finance & Loans',
        icon: Icons.account_balance_wallet_outlined,
        ownerLabel: 'Integer Paise Ledger + EMI',
        description:
            'Precision-safe INR paise expense/income ledger, loans, and EMI tracking.',
        onTapOverride: (financeRepository == null || servicesRepository == null)
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FinanceLoansScreen(
                      financeRepository: financeRepository!,
                      servicesRepository: servicesRepository!,
                      dashboardController: dashboardController,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Cold Storage Finder',
        icon: Icons.ac_unit_rounded,
        ownerLabel: 'Local SQLite Directory',
        description:
            'Locate nearby cold storage capacity to prevent post-harvest spoilage.',
        offlineReady: true,
        onTapOverride: marketplaceRepository == null
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EquipmentAndStorageScreen(
                      marketplaceRepository: marketplaceRepository!,
                      dashboardController: dashboardController,
                      initialTabIndex: 1,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Govt Schemes & Insurance',
        icon: Icons.policy_outlined,
        ownerLabel: 'PM-KISAN / PMFBY / KCC',
        description:
            'Eligible central/state agricultural subsidies and crop insurance tracking.',
        onTapOverride: servicesRepository == null
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SchemesAndInsuranceScreen(
                      servicesRepository: servicesRepository!,
                      dashboardController: dashboardController,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Daily Farming Tasks',
        icon: Icons.task_alt_rounded,
        ownerLabel: 'Local SQLite (${dashState.pendingTasks.length} pending)',
        description:
            'Personalized daily field tasks, reminders, and worker assignments.',
        onTapOverride: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                FarmingTasksScreen(dashboardController: dashboardController),
          ),
        ),
      ),
      QuickServiceItem(
        title: 'Agri Equipment',
        icon: Icons.agriculture_rounded,
        ownerLabel: 'Equipment Rental Market',
        description:
            'Discover and rent tractors, harvesters, and sprayers nearby.',
        onTapOverride: marketplaceRepository == null
            ? onOpenMarketplaceTab
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EquipmentAndStorageScreen(
                      marketplaceRepository: marketplaceRepository!,
                      dashboardController: dashboardController,
                      initialTabIndex: 0,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Farmer Community',
        icon: Icons.groups_outlined,
        ownerLabel: 'Local-First + Cloud Sync',
        description:
            'Peer knowledge sharing and regional farmer discussions.',
        offlineReady: true,
        onTapOverride: (communityRepository == null || profileController == null)
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CommunityScreen(
                      communityRepository: communityRepository!,
                      dashboardController: dashboardController,
                      profileController: profileController!,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Knowledge Hub',
        icon: Icons.menu_book_outlined,
        ownerLabel: 'Offline Crop Library',
        description:
            'Curated crop library, soil health practices, and pest advisories.',
        onTapOverride: servicesRepository == null
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MandiAndKnowledgeScreen(
                      servicesRepository: servicesRepository!,
                      initialTabIndex: 1,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Sustainability',
        icon: Icons.eco_outlined,
        ownerLabel: 'Resource & Impact Metrics',
        description:
            'Water saved, agricultural waste recycled, and sustainability metrics.',
        onTapOverride: servicesRepository == null
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SustainabilityDashboardScreen(
                      servicesRepository: servicesRepository!,
                      dashboardController: dashboardController,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'AI Agent Activity',
        icon: Icons.history_rounded,
        ownerLabel: 'Local SQLite (${dashState.recentActivities.length} logs)',
        description:
            'Audit trail of autonomous agent recommendations and approval status.',
        onTapOverride: orchestratorController == null
            ? onOpenAiTab
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AgentActivityHistoryScreen(
                      orchestratorController: orchestratorController!,
                    ),
                  ),
                ),
      ),
      QuickServiceItem(
        title: 'Farm Worker Hiring',
        icon: Icons.engineering_outlined,
        ownerLabel: 'Tasks & Worker Assignments',
        description:
            'Assign local farm workers to daily tasks and track completion.',
        offlineReady: true,
        onTapOverride: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                FarmingTasksScreen(dashboardController: dashboardController),
          ),
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Quick Services',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: services.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.96,
          ),
          itemBuilder: (BuildContext context, int index) {
            final QuickServiceItem item = services[index];
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: item.onTapOverride ??
                  () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ModulePlaceholderScreen(
                            title: item.title,
                            description: item.description,
                            ownerLabel: item.ownerLabel,
                            icon: item.icon,
                            offlineReady: item.offlineReady,
                          ),
                        ),
                      ),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    CircleAvatar(
                      radius: 20,
                      backgroundColor:
                          colorScheme.primaryContainer.withValues(alpha: 0.7),
                      foregroundColor: colorScheme.primary,
                      child: Icon(item.icon, size: 20),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
