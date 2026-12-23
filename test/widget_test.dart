import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:krishiveda/app/krishiveda_app.dart';
import 'package:krishiveda/core/constants/app_constants.dart';

void main() {
  testWidgets('Launch screen displays KRISHIVEDA title and tagline', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KrishivedaApp());

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.appTagline), findsOneWidget);
  });

  testWidgets('App builds cleanly in dark mode', (WidgetTester tester) async {
    await tester.pumpWidget(const KrishivedaApp(themeMode: ThemeMode.dark));

    final BuildContext context = tester.element(find.text(AppConstants.appName));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
