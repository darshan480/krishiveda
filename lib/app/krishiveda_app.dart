import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/localization/app_localizations.dart';
import '../core/theme/app_theme.dart';
import 'navigation/app_routes.dart';

/// Root Flutter application widget configuring theme, localization, and routes.
class KrishivedaApp extends StatelessWidget {
  const KrishivedaApp({super.key, this.themeMode = ThemeMode.system});

  /// Theme mode override, defaulting to system light/dark preference.
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: AppLocalizationsConfig.defaultLocale,
      supportedLocales: AppLocalizationsConfig.supportedLocales,
      localizationsDelegates: AppLocalizationsConfig.localizationsDelegates,
      initialRoute: AppRoutes.launch,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
