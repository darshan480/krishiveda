import 'package:flutter/material.dart';

import '../../data/models/user_role.dart';
import '../../features/launch/presentation/launch_screen.dart';

/// Centralized route names and role-based navigation contracts.
abstract final class AppRoutes {
  static const String launch = '/';

  /// Resolves the future home route for a primary [UserRole].
  ///
  /// During Phase 1, all roles resolve to the launch screen until role-specific
  /// workspaces are implemented in subsequent phases.
  static String initialRouteForRole(UserRole role) {
    switch (role) {
      case UserRole.farmer:
      case UserRole.farmWorker:
      case UserRole.buyer:
      case UserRole.sellerSupplier:
      case UserRole.equipmentProvider:
      case UserRole.coldStorageProvider:
      case UserRole.agriculturalExpert:
        return launch;
    }
  }

  /// Route generator supporting structured expansion for future role shells.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case launch:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const LaunchScreen(),
        );
    }
  }
}
