import 'package:sqflite/sqflite.dart';

import '../database_constants.dart';
import '../schema/core_tables_sql.dart';
import '../schema/ecosystem_tables_sql.dart';

/// Handles SQLite configuration, initial schema creation, and versioned
/// forward migrations.
abstract final class DatabaseMigrator {
  /// Enables SQLite foreign key constraint enforcement on every connection.
  static Future<void> onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Creates all KRISHIVEDA tables and indexes atomically during initial setup.
  static Future<void> onCreate(Database db, int version) async {
    final Batch batch = db.batch();

    for (final String sql in CoreTablesSql.createStatements) {
      batch.execute(sql);
    }
    for (final String sql in EcosystemTablesSql.createStatements) {
      batch.execute(sql);
    }
    for (final String sql in CoreTablesSql.indexStatements) {
      batch.execute(sql);
    }
    for (final String sql in EcosystemTablesSql.indexStatements) {
      batch.execute(sql);
    }

    await batch.commit(noResult: true);
  }

  /// Runs ordered incremental schema migrations from [oldVersion] to [newVersion].
  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    for (int targetVersion = oldVersion + 1;
        targetVersion <= newVersion;
        targetVersion++) {
      await _migrateToVersion(db, targetVersion);
    }
  }

  static Future<void> _migrateToVersion(Database db, int version) async {
    switch (version) {
      case 1:
        await onCreate(db, 1);
      case 2:
        await _migrateV1ToV2(db);
      default:
        throw UnsupportedError(
          'Unsupported SQLite schema migration target version: $version',
        );
    }
  }

  /// Non-destructive v1 -> v2 migration adding multi-role profile fields,
  /// verification status, and user preferences columns.
  static Future<void> _migrateV1ToV2(Database db) async {
    await _addColumnIfMissing(db, DbTables.users, 'photo_path TEXT');
    await _addColumnIfMissing(db, DbTables.users, 'state TEXT');
    await _addColumnIfMissing(db, DbTables.users, 'district TEXT');
    await _addColumnIfMissing(db, DbTables.users, 'village_or_city TEXT');
    await _addColumnIfMissing(
      db,
      DbTables.users,
      'profile_completed INTEGER NOT NULL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      DbTables.users,
      'role_onboarding_completed INTEGER NOT NULL DEFAULT 0',
    );

    await _addColumnIfMissing(
      db,
      DbTables.userRoles,
      "verification_status TEXT NOT NULL DEFAULT 'unverified'",
    );

    await _addColumnIfMissing(
      db,
      DbTables.farmerProfiles,
      'primary_crops TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.farmerProfiles,
      'approx_land_area REAL',
    );
    await _addColumnIfMissing(
      db,
      DbTables.farmerProfiles,
      "land_area_unit TEXT DEFAULT 'acre'",
    );

    await _addColumnIfMissing(
      db,
      DbTables.workerProfiles,
      'experience_years INTEGER',
    );
    await _addColumnIfMissing(
      db,
      DbTables.workerProfiles,
      'preferred_location TEXT',
    );

    await _addColumnIfMissing(
      db,
      DbTables.buyerProfiles,
      'preferred_location TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.buyerProfiles,
      'approx_purchase_qty TEXT',
    );

    await _addColumnIfMissing(
      db,
      DbTables.sellerProfiles,
      'service_locations TEXT',
    );

    await _addColumnIfMissing(
      db,
      DbTables.equipmentProviderProfiles,
      'is_available INTEGER NOT NULL DEFAULT 1',
    );

    await _addColumnIfMissing(
      db,
      DbTables.coldStorageProviderProfiles,
      'supported_commodities TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.coldStorageProviderProfiles,
      'facility_location TEXT',
    );

    await _addColumnIfMissing(
      db,
      DbTables.expertProfiles,
      'experience_years INTEGER',
    );

    await _addColumnIfMissing(
      db,
      DbTables.userPreferences,
      'active_role_id TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.userPreferences,
      'notifications_enabled INTEGER NOT NULL DEFAULT 1',
    );
  }

  static Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String columnDefinition,
  ) async {
    final String columnName = columnDefinition.trim().split(RegExp(r'\s+')).first;
    final List<Map<String, Object?>> columns =
        await db.rawQuery('PRAGMA table_info($table)');
    final bool exists = columns.any(
      (Map<String, Object?> col) => col['name'] == columnName,
    );
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDefinition');
    }
  }
}
