import 'package:sqflite/sqflite.dart';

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
      default:
        throw UnsupportedError(
          'Unsupported SQLite schema migration target version: $version',
        );
    }
  }
}
