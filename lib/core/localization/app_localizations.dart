import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Supported locale configuration and delegates for multilingual readiness.
abstract final class AppLocalizationsConfig {
  static const Locale defaultLocale = Locale('en');

  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ];

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ];
}

/// English, Hindi (`hi`), and Marathi (`mr`) UI localization strings across
/// navigation, dashboard, farm, crop, tasks, profile, and KRISHI AI.
class AppStrings {
  const AppStrings._(this.code);

  final String code;

  static AppStrings of(BuildContext context) {
    final String lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return forCode(lang);
  }

  static AppStrings forCode(String code) => AppStrings._(
        (code == 'hi' || code == 'mr') ? code : 'en',
      );

  String _pick(String en, String hi, String mr) {
    switch (code) {
      case 'hi':
        return hi;
      case 'mr':
        return mr;
      default:
        return en;
    }
  }

  // Navigation
  String get navHome => _pick('Home', 'होम', 'मुख्यपृष्ठ');
  String get navMyFarm => _pick('My Farm', 'मेरा खेत', 'माझी शेती');
  String get navKrishiAi => _pick('KRISHI AI', 'कृषि AI', 'कृषी AI');
  String get navMarketplace => _pick('Marketplace', 'बाज़ार', 'बाजारपेठ');
  String get navMore => _pick('More', 'अधिक', 'अधिक');

  // Greetings & Dashboard
  String get goodMorning => _pick('Good Morning', 'सुप्रभात', 'शुभ सकाळ');
  String get goodAfternoon => _pick('Good Afternoon', 'नमस्कार', 'शुभ दुपार');
  String get goodEvening => _pick('Good Evening', 'शुभ संध्या', 'शुभ संध्याकाळ');
  String get farmsLabel => _pick('Farms', 'खेत', 'शेतं');
  String get activeCropsLabel => _pick('Active Crops', 'सक्रिय फसलें', 'सक्रिय पिके');
  String get pendingTasksLabel => _pick('Pending Tasks', 'लंबित कार्य', 'प्रलंबित कामे');
  String get dailyBriefing =>
      _pick('Daily Farm Briefing', 'दैनिक कृषि सारांश', 'दैनिक शेती सारांश');
  String get speakBriefing =>
      _pick('Speak Briefing', 'सारांश सुनें', 'सारांश ऐका');

  // KRISHI AI & Voice
  String get askHint => _pick(
        'Ask KRISHI AI in English, Hindi, or Marathi...',
        'कृषि AI से हिंदी, मराठी या अंग्रेज़ी में पूछें...',
        'कृषी AI ला मराठी, हिंदी किंवा इंग्रजीत विचारा...',
      );
  String get tapToSpeak => _pick('Listen', 'बोलें', 'बोला');
  String get stopListening => _pick('Stop', 'रोकें', 'थांबवा');
  String get replayVoice => _pick('Replay', 'दोबारा सुनें', 'पुन्हा ऐका');
  String get autoSpeakLabel => _pick('Auto-speak', 'स्वतः बोलें', 'स्वयं आवाज');
  String get offlineMode => _pick('Offline Mode', 'ऑफ़लाइन मोड', 'ऑफलाइन मोड');
}
