import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/localization/app_localizations.dart';
import '../core/services/open_meteo_weather_provider.dart';
import '../core/services/proactive_monitor_service.dart';
import '../core/sync/sync_engine.dart';
import '../core/theme/app_theme.dart';
import '../data/repositories/repository_contracts.dart';
import '../data/repositories/sqlite_marketplace_repository.dart';
import '../data/repositories/sqlite_notification_repository.dart';
import '../data/repositories/sqlite_services_repository.dart';
import '../features/community/data/community_repository.dart';
import '../features/ai_companion/presentation/orchestrator_controller.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/home/presentation/dashboard_controller.dart';
import '../features/profile/presentation/profile_controller.dart';
import 'navigation/app_routes.dart';

/// Root Flutter application widget configuring theme, localization, and routes.
class KrishivedaApp extends StatelessWidget {
  const KrishivedaApp({
    super.key,
    this.themeMode = ThemeMode.system,
    this.authController,
    this.profileController,
    this.dashboardController,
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

  /// Theme mode override, defaulting to persisted user preference or system.
  final ThemeMode themeMode;

  /// Optional injected [AuthController] enabling full auth navigation.
  final AuthController? authController;

  /// Optional injected [ProfileController] enabling role/profile onboarding
  /// and persistent theme/locale preferences.
  final ProfileController? profileController;

  /// Optional injected [DashboardController] enabling the 5-tab main shell.
  final DashboardController? dashboardController;

  /// Optional injected [OrchestratorController] enabling KRISHI AI orchestration.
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
  Widget build(BuildContext context) {
    final ProfileController? profile = profileController;
    if (profile == null) {
      return _buildMaterialApp(
        activeThemeMode: themeMode,
        activeLocale: AppLocalizationsConfig.defaultLocale,
      );
    }

    return ListenableBuilder(
      listenable: profile,
      builder: (BuildContext context, _) {
        final ThemeMode resolvedTheme = profile.state.preferences == null
            ? themeMode
            : profile.state.themeMode;
        return _buildMaterialApp(
          activeThemeMode: resolvedTheme,
          activeLocale: profile.state.locale,
        );
      },
    );
  }

  Widget _buildMaterialApp({
    required ThemeMode activeThemeMode,
    required Locale activeLocale,
  }) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: activeThemeMode,
      locale: activeLocale,
      supportedLocales: AppLocalizationsConfig.supportedLocales,
      localizationsDelegates: AppLocalizationsConfig.localizationsDelegates,
      initialRoute: AppRoutes.launch,
      onGenerateRoute: (RouteSettings settings) => AppRoutes.onGenerateRoute(
        settings,
        authController: authController,
        profileController: profileController,
        dashboardController: dashboardController,
        orchestratorController: orchestratorController,
        marketplaceRepository: marketplaceRepository,
        financeRepository: financeRepository,
        servicesRepository: servicesRepository,
        syncEngine: syncEngine,
        notificationRepository: notificationRepository,
        proactiveMonitorService: proactiveMonitorService,
        communityRepository: communityRepository,
        weatherProvider: weatherProvider,
      ),
    );
  }
}
