import 'package:flutter/material.dart';

import '../../../data/models/user_role.dart';

/// UI metadata helpers for the 7 KRISHIVEDA ecosystem roles.
extension UserRoleUi on UserRole {
  IconData get icon {
    switch (this) {
      case UserRole.farmer:
        return Icons.agriculture_rounded;
      case UserRole.farmWorker:
        return Icons.engineering_rounded;
      case UserRole.buyer:
        return Icons.shopping_bag_outlined;
      case UserRole.sellerSupplier:
        return Icons.storefront_outlined;
      case UserRole.equipmentProvider:
        return Icons.precision_manufacturing_outlined;
      case UserRole.coldStorageProvider:
        return Icons.ac_unit_rounded;
      case UserRole.agriculturalExpert:
        return Icons.school_outlined;
    }
  }
}

/// Maps persisted preference strings to Flutter [ThemeMode] and [Locale].
abstract final class PreferenceMappers {
  static ThemeMode themeModeFromString(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static String themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  static String languageDisplayName(String code) {
    switch (code) {
      case 'hi':
        return 'Hindi (हिन्दी) — Preview';
      case 'mr':
        return 'Marathi (मराठी) — Preview';
      case 'en':
      default:
        return 'English';
    }
  }
}
