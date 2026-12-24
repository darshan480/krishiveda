import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Material 3 light and dark theme configuration for KRISHIVEDA.
///
/// Uses bundled `Inter` (with `NotoSansDevanagari` fallback for Hindi/Marathi)
/// so device-specific custom/handwritten system fonts never override app UI.
abstract final class AppTheme {
  static const String primaryFontFamily = 'Inter';
  static const List<String> fontFallback = <String>['NotoSansDevanagari'];

  static TextTheme _buildTextTheme(TextTheme base, Color primary, Color secondary) {
    return base
        .copyWith(
          headlineSmall: base.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: primary,
            letterSpacing: -0.3,
          ),
          titleLarge: base.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: primary,
            letterSpacing: -0.2,
          ),
          titleMedium: base.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: primary,
          ),
          titleSmall: base.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: primary,
          ),
          bodyLarge: base.bodyLarge?.copyWith(
            fontWeight: FontWeight.w400,
            color: primary,
            height: 1.4,
          ),
          bodyMedium: base.bodyMedium?.copyWith(
            fontWeight: FontWeight.w400,
            color: primary,
            height: 1.4,
          ),
          bodySmall: base.bodySmall?.copyWith(
            fontWeight: FontWeight.w400,
            color: secondary,
            height: 1.35,
          ),
          labelLarge: base.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: primary,
          ),
          labelMedium: base.labelMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: secondary,
          ),
        )
        .apply(
          fontFamily: primaryFontFamily,
          fontFamilyFallback: fontFallback,
        );
  }

  /// Bright, fresh light theme (#FFFFFF main background, #F8FAF9 secondary).
  static ThemeData get lightTheme {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primaryGreen,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lightMint,
      onPrimaryContainer: AppColors.primaryText,
      secondary: AppColors.primaryGreenDark,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lightMint,
      onSecondaryContainer: AppColors.primaryText,
      tertiary: AppColors.weatherSun,
      onTertiary: AppColors.primaryText,
      tertiaryContainer: AppColors.weatherSunSoft,
      onTertiaryContainer: AppColors.primaryText,
      error: Color(0xFFDC2626),
      onError: Colors.white,
      errorContainer: Color(0xFFFEE2E2),
      onErrorContainer: Color(0xFF7F1D1D),
      surface: AppColors.mainBackground,
      onSurface: AppColors.primaryText,
      surfaceContainerLowest: AppColors.cardBackground,
      surfaceContainerLow: AppColors.secondaryBackground,
      surfaceContainer: AppColors.secondaryBackground,
      surfaceContainerHigh: AppColors.lightMint,
      onSurfaceVariant: AppColors.secondaryText,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
      shadow: Color(0x12000000),
      scrim: Color(0x52000000),
      inverseSurface: AppColors.primaryText,
      onInverseSurface: Colors.white,
      inversePrimary: Color(0xFF4ADE80),
    );

    final TextTheme textTheme = _buildTextTheme(
      Typography.material2021().black,
      AppColors.primaryText,
      AppColors.secondaryText,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: primaryFontFamily,
      fontFamilyFallback: fontFallback,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.mainBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.mainBackground,
        foregroundColor: AppColors.primaryText,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: primaryFontFamily,
          fontFamilyFallback: fontFallback,
          color: AppColors.primaryText,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.secondaryBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.cardBackground,
        indicatorColor: AppColors.lightMint,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
          (Set<WidgetState> states) {
            final bool selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontFamily: primaryFontFamily,
              fontFamilyFallback: fontFallback,
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.primaryGreen : AppColors.secondaryText,
            );
          },
        ),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (Set<WidgetState> states) {
            final bool selected = states.contains(WidgetState.selected);
            return IconThemeData(
              size: 21,
              color: selected ? AppColors.primaryGreen : AppColors.secondaryText,
            );
          },
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }

  /// Dark theme preserving high-contrast readability and bundled typography.
  static ThemeData get darkTheme {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF22C55E),
      onPrimary: Color(0xFF052E16),
      primaryContainer: AppColors.darkMint,
      onPrimaryContainer: AppColors.darkPrimaryText,
      secondary: Color(0xFF4ADE80),
      onSecondary: Color(0xFF052E16),
      secondaryContainer: AppColors.darkMint,
      onSecondaryContainer: AppColors.darkPrimaryText,
      tertiary: AppColors.weatherSun,
      onTertiary: Color(0xFF1F1600),
      tertiaryContainer: Color(0xFF3B2D0B),
      onTertiaryContainer: Color(0xFFFEF3C7),
      error: Color(0xFFF87171),
      onError: Color(0xFF450A0A),
      errorContainer: Color(0xFF7F1D1D),
      onErrorContainer: Color(0xFFFEE2E2),
      surface: AppColors.darkBackground,
      onSurface: AppColors.darkPrimaryText,
      surfaceContainerLowest: AppColors.darkCard,
      surfaceContainerLow: AppColors.darkBackground,
      surfaceContainer: Color(0xFF152019),
      surfaceContainerHigh: AppColors.darkMint,
      onSurfaceVariant: AppColors.darkSecondaryText,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkBorder,
      shadow: Color(0x3D000000),
      scrim: Color(0x80000000),
      inverseSurface: AppColors.darkPrimaryText,
      onInverseSurface: AppColors.darkBackground,
      inversePrimary: AppColors.primaryGreen,
    );

    final TextTheme textTheme = _buildTextTheme(
      Typography.material2021().white,
      AppColors.darkPrimaryText,
      AppColors.darkSecondaryText,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: primaryFontFamily,
      fontFamilyFallback: fontFallback,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.darkPrimaryText,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkCard,
        indicatorColor: AppColors.darkMint,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 0,
        height: 64,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
