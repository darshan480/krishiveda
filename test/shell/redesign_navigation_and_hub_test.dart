import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/app/navigation/feature_registry.dart';
import 'package:krishiveda/core/theme/app_theme.dart';
import 'package:krishiveda/features/home/presentation/widgets/illustrated_weather_card.dart';
import 'package:krishiveda/features/services/presentation/screens/knowledge_hub_screen.dart';

void main() {
  test('AppFeatureRegistry enforces 5 tabs, 6 Home cards, and zero duplicates',
      () {
    expect(
      PrimaryNavDestination.values.map((PrimaryNavDestination d) => d.label),
      <String>['Home', 'My Farm', 'Community', 'Market', 'More'],
    );
    expect(
      AppFeatureRegistry.homeEssentials.map((AppFeatureEntry e) => e.title),
      <String>[
        'Agri Equipment',
        'Crop Disease',
        'My Crop',
        'Waste to Value',
        'Smart Irrigation',
        'Government Schemes',
      ],
    );
    expect(AppFeatureRegistry.findDuplicateFeatureIds(), isEmpty);
  });

  testWidgets('KnowledgeHubScreen renders 6 approved categories and filters search',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const KnowledgeHubScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('Crop Library'), findsWidgets);
    expect(find.text('Farming Techniques'), findsWidgets);
    expect(find.text('Government Scheme Information'), findsWidgets);
    await tester.drag(
      find.byType(ListView).first,
      const Offset(-350, 0),
    );
    await tester.pump();
    expect(find.text('Waste Utilization'), findsWidgets);
    await tester.drag(
      find.byType(ListView).first,
      const Offset(-350, 0),
    );
    await tester.pump();
    expect(find.text('Farming Videos'), findsWidgets);
    await tester.drag(
      find.byType(ListView).first,
      const Offset(-300, 0),
    );
    await tester.pump();
    expect(find.text('Articles and Updates'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'PM-KISAN');
    await tester.pump();
    expect(find.text('Understanding PM-KISAN & PMFBY Coverage'), findsOneWidget);
  });

  testWidgets('IllustratedWeatherCard opens WeatherForecastScreen on View Forecast',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: IllustratedWeatherCard(locationLabel: 'Nashik, MH'),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Farm Weather'), findsOneWidget);
    expect(find.text('View Forecast'), findsOneWidget);
    await tester.tap(find.text('View Forecast'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Farm Weather Forecast'), findsOneWidget);
  });
}
