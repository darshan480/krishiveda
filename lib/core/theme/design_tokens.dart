import 'package:flutter/material.dart';

/// Centralized KRISHIVEDA design tokens matching the approved bright, minimal,
/// commercial agricultural UI system.
abstract final class AppColors {
  // Light Palette (Main background #FFFFFF, Secondary #F8FAF9, Accent #16A34A)
  static const Color primaryGreen = Color(0xFF16A34A);
  static const Color primaryGreenDark = Color(0xFF15803D);
  static const Color lightMint = Color(0xFFEAF9EF);
  static const Color mainBackground = Color(0xFFFFFFFF);
  static const Color secondaryBackground = Color(0xFFF8FAF9);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color primaryText = Color(0xFF17251D);
  static const Color secondaryText = Color(0xFF718078);
  static const Color border = Color(0xFFE6ECE8);

  // Weather & small agricultural icon accents only
  static const Color weatherSun = Color(0xFFF59E0B);
  static const Color weatherSunSoft = Color(0xFFFEF3C7);
  static const Color weatherSky = Color(0xFFE0F2FE);

  // Dark Palette
  static const Color darkBackground = Color(0xFF0F1712);
  static const Color darkCard = Color(0xFF17221B);
  static const Color darkMint = Color(0xFF1D3325);
  static const Color darkBorder = Color(0xFF28382E);
  static const Color darkPrimaryText = Color(0xFFF1F5F2);
  static const Color darkSecondaryText = Color(0xFF9CAFA3);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double pill = 999;
}
