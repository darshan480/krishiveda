import 'package:flutter/material.dart';

import '../../../../app/navigation/feature_registry.dart';
import '../../../../core/services/open_meteo_weather_provider.dart';
import '../../../../core/services/proactive_monitor_service.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/repositories/repository_contracts.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../../data/repositories/sqlite_notification_repository.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../ai_companion/presentation/orchestrator_controller.dart';
import '../../ai_companion/presentation/screens/krishi_ai_tab.dart';
import '../../ai_companion/presentation/widgets/floating_krishi_ai_button.dart';
import '../../ai_companion/presentation/widgets/krishi_voice_overlay_sheet.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../community/data/community_repository.dart';
import '../../community/presentation/screens/community_screen.dart';
import '../../farm/presentation/screens/my_farm_tab.dart';
import '../../home/presentation/dashboard_controller.dart';
import '../../home/presentation/screens/home_dashboard_tab.dart';
import '../../integrations/presentation/module_placeholder_screen.dart';
import '../../marketplace/presentation/screens/marketplace_tab.dart';
import '../../more/presentation/screens/more_tab.dart';
import '../../profile/presentation/profile_controller.dart';

/// Main 5-destination authenticated shell (`Home`, `My Farm`, `Community`,
/// `Market`, `More`) preserving tab state via [IndexedStack] and displaying
/// the floating KRISHI AI assistant across all tabs.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    required this.authController,
    required this.profileController,
    required this.dashboardController,
    this.orchestratorController,
    this.marketplaceRepository,
    this.financeRepository,
    this.servicesRepository,
    this.syncEngine,
    this.notificationRepository,
    this.proactiveMonitorService,
    this.communityRepository,
    this.weatherProvider,
  });

  final AuthController authController;
  final ProfileController profileController;
  final DashboardController dashboardController;
  final OrchestratorController? orchestratorController;
  final SqliteMarketplaceRepository? marketplaceRepository;
  final FinanceRepository? financeRepository;
  final SqliteServicesRepository? servicesRepository;
  final SyncEngine? syncEngine;
  final SqliteNotificationRepository? notificationRepository;
  final ProactiveMonitorService? proactiveMonitorService;
  final SqliteCommunityRepository? communityRepository;
  final OpenMeteoWeatherProvider? weatherProvider;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.profileController.state.user == null) {
        widget.profileController.loadCurrentUser();
      }
      widget.dashboardController.loadDashboardData();
    });
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  void _openFullKrishiAiChat() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('KRISHI AI')),
          body: KrishiAiTab(
            authController: widget.authController,
            profileController: widget.profileController,
            dashboardController: widget.dashboardController,
            orchestratorController: widget.orchestratorController,
          ),
        ),
      ),
    );
  }

  void _openKrishiVoicePanel() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KrishiVoiceOverlaySheet(
        authController: widget.authController,
        profileController: widget.profileController,
        orchestratorController: widget.orchestratorController,
        dashboardController: widget.dashboardController,
        marketplaceRepository: widget.marketplaceRepository,
        financeRepository: widget.financeRepository,
        servicesRepository: widget.servicesRepository,
        onOpenFullChat: _openFullKrishiAiChat,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color borderColor = isDark ? AppColors.darkBorder : AppColors.border;

    const List<PrimaryNavDestination> navItems = PrimaryNavDestination.values;
    final List<String> titles = <String>[
      '',
      'My Farm',
      'Farmer Community',
      'Marketplace',
      'More',
    ];

    return Scaffold(
      appBar: _currentIndex == 0
          ? null
          : AppBar(title: Text(titles[_currentIndex])),
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            IndexedStack(
              index: _currentIndex,
              children: <Widget>[
                HomeDashboardTab(
                  authController: widget.authController,
                  profileController: widget.profileController,
                  dashboardController: widget.dashboardController,
                  onNavigateTab: _selectTab,
                  notificationRepository: widget.notificationRepository,
                  proactiveMonitorService: widget.proactiveMonitorService,
                  weatherProvider: widget.weatherProvider,
                  orchestratorController: widget.orchestratorController,
                  marketplaceRepository: widget.marketplaceRepository,
                  financeRepository: widget.financeRepository,
                  servicesRepository: widget.servicesRepository,
                  communityRepository: widget.communityRepository,
                ),
                MyFarmTab(dashboardController: widget.dashboardController),
                widget.communityRepository != null
                    ? CommunityScreen(
                        communityRepository: widget.communityRepository!,
                        dashboardController: widget.dashboardController,
                        profileController: widget.profileController,
                        embedded: true,
                      )
                    : const ModulePlaceholderScreen(
                        title: 'Farmer Community',
                        description:
                            'Regional farmer Q&A, discussions, and expert assistance.',
                        ownerLabel: 'Community Module',
                        icon: Icons.groups_outlined,
                      ),
                MarketplaceTab(
                  marketplaceRepository: widget.marketplaceRepository,
                  servicesRepository: widget.servicesRepository,
                  dashboardController: widget.dashboardController,
                  orchestratorController: widget.orchestratorController,
                ),
                MoreTab(
                  authController: widget.authController,
                  profileController: widget.profileController,
                  dashboardController: widget.dashboardController,
                  financeRepository: widget.financeRepository,
                  servicesRepository: widget.servicesRepository,
                  orchestratorController: widget.orchestratorController,
                  syncEngine: widget.syncEngine,
                  notificationRepository: widget.notificationRepository,
                  proactiveMonitorService: widget.proactiveMonitorService,
                  communityRepository: widget.communityRepository,
                ),
              ],
            ),
            Positioned(
              right: 16,
              bottom: 14,
              child: FloatingKrishiAiButton(
                onPressed: _openKrishiVoicePanel,
                isOffline: widget.authController.state.isOfflineSession,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: borderColor, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _selectTab,
          destinations: navItems
              .map(
                (PrimaryNavDestination d) => NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: d.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
