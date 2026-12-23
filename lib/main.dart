import 'package:flutter/widgets.dart';

import 'app/krishiveda_app.dart';
import 'core/database/sqlite_database_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await SqliteDatabaseService.instance.initialize();
    debugPrint(
      'KRISHIVEDA SQLite initialized: ${SqliteDatabaseService.instance.databaseName} '
      '(v${SqliteDatabaseService.instance.schemaVersion})',
    );
  } catch (error, stackTrace) {
    debugPrint('KRISHIVEDA SQLite initialization failed: $error\n$stackTrace');
  }

  runApp(const KrishivedaApp());
}
