import 'package:flutter/material.dart';

import '../../data/models/user_role.dart';
import '../../core/services/open_meteo_weather_provider.dart';
import '../../core/services/proactive_monitor_service.dart';
import '../../core/sync/sync_engine.dart';
import '../../data/repositories/repository_contracts.dart';
import '../../data/repositories/sqlite_marketplace_repository.dart';
import '../../data/repositories/sqlite_notification_repository.dart';
import '../../data/repositories/sqlite_services_repository.dart';
import '../../features/community/data/community_repository.dart';
import '../../features/ai_companion/presentation/orchestrator_controller.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/authentication_guard.dart';
import '../../features/auth/presentation/screens/authenticated_placeholder_screen.dart';
import '../../features/auth/presentation/screens/email_verification_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/home/presentation/dashboard_controller.dart';
import '../../features/launch/presentation/launch_screen.dart';
import '../../features/profile/presentation/profile_controller.dart';
import '../../features/profile/presentation/screens/authenticated_landing_screen.dart';
import '../../features/profile/presentation/screens/manage_roles_screen.dart';
import '../../features/profile/presentation/screens/my_profile_screen.dart';
import '../../features/profile/presentation/screens/profile_setup_screen.dart';
import '../../features/profile/presentation/screens/role_selection_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/shell/presentation/main_shell_screen.dart';

/// Centralized route names and authentication-aware navigation generator.
abstract final class AppRoutes {
  static const String launch = '/';
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String emailVerification = '/email-verification';
  static const String roleSelection = '/role-selection';
  static const String profileSetup = '/profile-setup';
  static const String authenticatedHome = '/home';
  static const String myProfile = '/my-profile';
  static const String editProfile = '/edit-profile';
  static const String manageRoles = '/manage-roles';
  static const String settings = '/settings';

  /// Resolves the post-authentication route, bypassing completed onboarding
  /// steps for returning users.
  static String resolvePostAuthRoute(ProfileController? profileController) {
    if (profileController == null) {
      return authenticatedHome;
    }
    final ProfileState s = profileController.state;
    if (s.needsRoleSelection) {
      return roleSelection;
    }
    if (s.needsProfileSetup) {
      return profileSetup;
    }
    return authenticatedHome;
  }

  /// Resolves the future home route for a primary [UserRole].
  static String initialRouteForRole(UserRole role) {
    switch (role) {
      case UserRole.farmer:
      case UserRole.farmWorker:
      case UserRole.buyer:
      case UserRole.sellerSupplier:
      case UserRole.equipmentProvider:
      case UserRole.coldStorageProvider:
      case UserRole.agriculturalExpert:
        return authenticatedHome;
    }
  }

  /// Generates routes with [AuthController] and [ProfileController] injection.
  static Route<dynamic> onGenerateRoute(
    RouteSettings routeSettings, {
    AuthController? authController,
    ProfileController? profileController,
    DashboardController? dashboardController,
    OrchestratorController? orchestratorController,
    SqliteMarketplaceRepository? marketplaceRepository,
    FinanceRepository? financeRepository,
    SqliteServicesRepository? servicesRepository,
    SyncEngine? syncEngine,
    SqliteNotificationRepository? notificationRepository,
    ProactiveMonitorService? proactiveMonitorService,
    SqliteCommunityRepository? communityRepository,
    OpenMeteoWeatherProvider? weatherProvider,
  }) {
    if (authController == null) {
      return MaterialPageRoute<void>(
        settings: routeSettings,
        builder: (_) => const LaunchScreen(),
      );
    }

    switch (routeSettings.name) {
      case welcome:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => WelcomeScreen(authController: authController),
        );
      case login:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => LoginScreen(
            authController: authController,
            profileController: profileController,
          ),
        );
      case register:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => RegisterScreen(
            authController: authController,
            profileController: profileController,
          ),
        );
      case forgotPassword:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => ForgotPasswordScreen(authController: authController),
        );
      case emailVerification:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => EmailVerificationScreen(
            authController: authController,
            profileController: profileController,
          ),
        );
      case roleSelection:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => AuthenticationGuard(
            authController: authController,
            child: RoleSelectionScreen(profileController: profileController!),
          ),
        );
      case profileSetup:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => AuthenticationGuard(
            authController: authController,
            child: ProfileSetupScreen(profileController: profileController!),
          ),
        );
      case myProfile:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => AuthenticationGuard(
            authController: authController,
            child: MyProfileScreen(profileController: profileController!),
          ),
        );
      case editProfile:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => AuthenticationGuard(
            authController: authController,
            child: EditProfileScreen(profileController: profileController!),
          ),
        );
      case manageRoles:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => AuthenticationGuard(
            authController: authController,
            child: ManageRolesScreen(profileController: profileController!),
          ),
        );
      case settings:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => AuthenticationGuard(
            authController: authController,
            child: SettingsScreen(profileController: profileController!),
          ),
        );
      case authenticatedHome:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => AuthenticationGuard(
            authController: authController,
            child: profileController == null
                ? AuthenticatedPlaceholderScreen(
                    authController: authController,
                  )
                : dashboardController != null
                    ? MainShellScreen(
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
                      )
                    : AuthenticatedLandingScreen(
                        authController: authController,
                        profileController: profileController,
                      ),
          ),
        );
      case launch:
      default:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (_) => SplashScreen(
            authController: authController,
            profileController: profileController,
          ),
        );
    }
  }
}
