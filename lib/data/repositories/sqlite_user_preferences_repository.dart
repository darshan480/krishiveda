import '../../core/database/database_constants.dart';
import '../models/user_preferences.dart';
import 'sqlite_base_repository.dart';

/// Contract for persisting per-user locale, theme, and voice preferences.
abstract interface class UserPreferencesRepository {
  Future<UserPreferences?> getForUser(String userId);
  Future<UserPreferences> savePreferences(UserPreferences preferences);
}

/// SQLite implementation of [UserPreferencesRepository].
class SqliteUserPreferencesRepository extends SqliteBaseRepository
    implements UserPreferencesRepository {
  const SqliteUserPreferencesRepository(super.databaseService);

  @override
  Future<UserPreferences?> getForUser(String userId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.userPreferences,
      ownerId: userId,
      extraWhere: 'user_id = ?',
      extraArgs: <Object?>[userId],
    );
    return rows.isEmpty ? null : UserPreferences.fromMap(rows.first);
  }

  @override
  Future<UserPreferences> savePreferences(UserPreferences preferences) async {
    preferences.validate();
    final UserPreferences? existing = await getForUser(preferences.userId);
    if (existing == null) {
      await insertWithSync(
        table: DbTables.userPreferences,
        entity: preferences,
      );
      return preferences;
    }

    final UserPreferences updated = existing.copyWith(
      preferredLocale: preferences.preferredLocale,
      themeMode: preferences.themeMode,
      activeRoleId: preferences.activeRoleId,
      notificationsEnabled: preferences.notificationsEnabled,
      voiceAlertsEnabled: preferences.voiceAlertsEnabled,
      offlineModeOnly: preferences.offlineModeOnly,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateWithSync(table: DbTables.userPreferences, entity: updated);
    return (await getForUser(preferences.userId)) ?? updated;
  }
}
