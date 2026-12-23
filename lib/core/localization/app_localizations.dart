import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Supported locale configuration and delegates for multilingual readiness.
///
/// Full regional-language translation tables will be expanded in later phases.
abstract final class AppLocalizationsConfig {
  /// Default fallback locale for the application.
  static const Locale defaultLocale = Locale('en');

  /// Initial set of locales prepared for agricultural regional support.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ];

  /// Standard Flutter localization delegates required by [MaterialApp].
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ];
}
