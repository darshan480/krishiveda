import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/krishiveda_app.dart';
import 'core/config/supabase_config.dart';
import 'core/database/sqlite_database_service.dart';
import 'core/services/profile_photo_storage.dart';
import 'data/repositories/sqlite_role_profile_repository.dart';
import 'data/repositories/sqlite_user_preferences_repository.dart';
import 'data/repositories/sqlite_user_repository.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/secure_session_manager.dart';
import 'features/auth/data/supabase_auth_service.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/profile/presentation/profile_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SqliteDatabaseService dbService = SqliteDatabaseService.instance;
  try {
    await dbService.initialize();
    debugPrint(
      'KRISHIVEDA SQLite initialized: ${dbService.databaseName} '
      '(v${dbService.schemaVersion})',
    );
  } catch (error, stackTrace) {
    debugPrint('KRISHIVEDA SQLite initialization failed: $error\n$stackTrace');
  }

  final SupabaseConfig supabaseConfig = SupabaseConfig.fromEnvironment();
  if (supabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: supabaseConfig.url,
        publishableKey: supabaseConfig.anonKey,
      );
      debugPrint('KRISHIVEDA Supabase initialized.');
    } catch (error) {
      debugPrint('KRISHIVEDA Supabase initialization failed: $error');
    }
  } else {
    debugPrint(supabaseConfig.missingConfigMessage);
  }

  final SqliteUserRepository userRepository = SqliteUserRepository(dbService);
  final SqliteUserPreferencesRepository preferencesRepository =
      SqliteUserPreferencesRepository(dbService);

  final AuthController authController = AuthController(
    repository: AuthRepository(
      authService: SupabaseAuthService(config: supabaseConfig),
      sessionManager: SecureStorageSessionManager(),
      userRepository: userRepository,
      preferencesRepository: preferencesRepository,
    ),
  );

  final ProfileController profileController = ProfileController(
    authController: authController,
    userRepository: userRepository,
    roleProfileRepository: SqliteRoleProfileRepository(dbService),
    preferencesRepository: preferencesRepository,
    photoStorage: const LocalProfilePhotoStorage(),
  );

  runApp(
    KrishivedaApp(
      authController: authController,
      profileController: profileController,
    ),
  );
}
