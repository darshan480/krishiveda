import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/auth_strings.dart';
import '../../../../core/services/proactive_monitor_service.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/repositories/repository_contracts.dart';
import '../../../../data/repositories/sqlite_notification_repository.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../ai_companion/presentation/orchestrator_controller.dart';
import '../../../ai_companion/presentation/screens/agent_activity_history_screen.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../community/data/community_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';
import '../../../integrations/presentation/module_placeholder_screen.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../../../services/presentation/screens/finance_loans_screen.dart';
import '../../../services/presentation/screens/knowledge_hub_screen.dart';
import '../../../services/presentation/screens/services_hub_screens.dart';
import 'sync_status_screen.dart';

/// Clean grouped More tab containing only approved non-duplicated destinations:
/// - Profile & Roles
/// - Knowledge Hub, Finance & Loans, Sustainability Dashboard
/// - AI Agent Activity, Cloud Synchronization
/// - Settings, Help & Support, About KRISHIVEDA, Logout
class MoreTab extends StatelessWidget {
  const MoreTab({
    super.key,
    required this.authController,
    required this.profileController,
    required this.dashboardController,
    this.financeRepository,
    this.servicesRepository,
    this.orchestratorController,
    this.syncEngine,
    this.notificationRepository,
    this.proactiveMonitorService,
    this.communityRepository,
  });

  final AuthController authController;
  final ProfileController profileController;
  final DashboardController dashboardController;
  final FinanceRepository? financeRepository;
  final SqliteServicesRepository? servicesRepository;
  final OrchestratorController? orchestratorController;
  final SyncEngine? syncEngine;
  final SqliteNotificationRepository? notificationRepository;
  final ProactiveMonitorService? proactiveMonitorService;
  final SqliteCommunityRepository? communityRepository;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
      children: <Widget>[
        _sectionLabel('Account & Roles'),
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('My Profile'),
                subtitle: const Text('Common details, photo, and role badges'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.myProfile),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Manage Roles'),
                subtitle: const Text('Add, switch, or edit role profiles'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.manageRoles),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionLabel('Insights & Resources'),
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Knowledge Hub'),
                subtitle: const Text(
                  'Crop library, techniques, schemes & waste guides',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const KnowledgeHubScreen(),
                  ),
                ),
              ),
              const Divider(height: 1),
              _moduleTile(
                context,
                title: 'Finance and Loans',
                icon: Icons.account_balance_wallet_outlined,
                ownerLabel: 'Local SQLite Paise Ledger & EMI',
                description:
                    'Precision-safe INR paise expense/income ledger and loan tracking.',
                screenBuilder:
                    (financeRepository == null || servicesRepository == null)
                        ? null
                        : () => FinanceLoansScreen(
                              financeRepository: financeRepository!,
                              servicesRepository: servicesRepository!,
                              dashboardController: dashboardController,
                            ),
              ),
              const Divider(height: 1),
              _moduleTile(
                context,
                title: 'Sustainability Dashboard',
                icon: Icons.eco_outlined,
                ownerLabel: 'Real Recorded Waste & Impact',
                description:
                    'Waste recovered, equipment sharing, and sustainability metrics.',
                screenBuilder: servicesRepository == null
                    ? null
                    : () => SustainabilityDashboardScreen(
                          servicesRepository: servicesRepository!,
                          dashboardController: dashboardController,
                        ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionLabel('AI & Cloud'),
        Card(
          child: Column(
            children: <Widget>[
              _moduleTile(
                context,
                title: 'AI Agent Activity',
                icon: Icons.history_rounded,
                ownerLabel: 'Orchestrator Execution Logs',
                description:
                    'Audit trail of agent recommendations, tools, and approvals.',
                screenBuilder: orchestratorController == null
                    ? null
                    : () => AgentActivityHistoryScreen(
                          orchestratorController: orchestratorController!,
                        ),
              ),
              if (syncEngine != null) ...<Widget>[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_sync_outlined),
                  title: const Text('Cloud Synchronization'),
                  subtitle: const Text(
                    'Pending queue, conflicts, and Supabase sync',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SyncStatusScreen(
                        syncEngine: syncEngine!,
                        authController: authController,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionLabel('App & Support'),
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Settings'),
                subtitle: const Text('Language, theme, active role, alerts'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.settings),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.help_outline_rounded),
                title: const Text('Help and Support'),
                subtitle: const Text('Offline usage & troubleshooting guide'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (BuildContext context) => AlertDialog(
                    title: const Text('Help & Support'),
                    content: const Text(
                      'KRISHIVEDA works offline-first for farms, crops, tasks, ML disease detection, and crop recommendations. Use Cloud Synchronization under More whenever internet is restored.',
                    ),
                    actions: <Widget>[
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('About ${AppConstants.appName}'),
                subtitle: const Text(AppConstants.appTagline),
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: AppConstants.appName,
                  applicationVersion: '1.0.0',
                  applicationLegalese:
                      'KRISHIVEDA – An AI Ecosystem for Intelligent and Sustainable Agriculture.',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.logout_rounded, color: colorScheme.error),
                title: Text(
                  AuthStrings.signOut,
                  style: TextStyle(color: colorScheme.error),
                ),
                onTap: () async {
                  await authController.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.welcome,
                      (_) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.secondaryText,
        ),
      ),
    );
  }

  Widget _moduleTile(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String ownerLabel,
    required String description,
    Widget Function()? screenBuilder,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => screenBuilder != null
              ? screenBuilder()
              : ModulePlaceholderScreen(
                  title: title,
                  description: description,
                  ownerLabel: ownerLabel,
                  icon: icon,
                  offlineReady: true,
                ),
        ),
      ),
    );
  }
}
