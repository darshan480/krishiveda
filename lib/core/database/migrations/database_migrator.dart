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
      case 3:
        await _migrateV2ToV3(db);
      case 4:
        await _migrateV3ToV4(db);
      case 5:
        await _migrateV4ToV5(db);
      case 6:
        await _migrateV5ToV6(db);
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

  /// Non-destructive v2 -> v3 migration adding Phase 5 Digital Farm Profile
  /// and Crop Management columns.
  static Future<void> _migrateV2ToV3(Database db) async {
    await _addColumnIfMissing(db, DbTables.farms, 'farming_method TEXT');
    await _addColumnIfMissing(db, DbTables.farms, 'ownership_type TEXT');
    await _addColumnIfMissing(db, DbTables.farms, 'photo_path TEXT');
    await _addColumnIfMissing(
      db,
      DbTables.farms,
      'is_archived INTEGER NOT NULL DEFAULT 0',
    );

    await _addColumnIfMissing(
      db,
      DbTables.farmPlots,
      'is_archived INTEGER NOT NULL DEFAULT 0',
    );

    await _addColumnIfMissing(db, DbTables.soilProfiles, 'moisture_pct REAL');
    await _addColumnIfMissing(db, DbTables.soilProfiles, 'source_notes TEXT');

    await _addColumnIfMissing(
      db,
      DbTables.irrigationProfiles,
      'last_irrigated_at TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.irrigationProfiles,
      'planned_irrigation_at TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.irrigationProfiles,
      'water_usage_liters REAL',
    );
    await _addColumnIfMissing(db, DbTables.irrigationProfiles, 'notes TEXT');

    await _addColumnIfMissing(
      db,
      DbTables.cropRecords,
      'cultivated_area REAL',
    );
    await _addColumnIfMissing(
      db,
      DbTables.cropRecords,
      "area_unit TEXT NOT NULL DEFAULT 'acre'",
    );
    await _addColumnIfMissing(
      db,
      DbTables.cropRecords,
      "season TEXT NOT NULL DEFAULT 'kharif'",
    );

    await _addColumnIfMissing(
      db,
      DbTables.cropGrowthRecords,
      'plant_condition TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.cropGrowthRecords,
      'photo_path TEXT',
    );

    await _addColumnIfMissing(
      db,
      DbTables.cropDiseaseRecords,
      "diagnosis_status TEXT NOT NULL DEFAULT 'farmer_reported'",
    );
    await _addColumnIfMissing(
      db,
      DbTables.cropDiseaseRecords,
      'affected_area TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.cropDiseaseRecords,
      'photo_path TEXT',
    );
    await _addColumnIfMissing(
      db,
      DbTables.cropDiseaseRecords,
      "recovery_status TEXT NOT NULL DEFAULT 'active'",
    );
    await _addColumnIfMissing(
      db,
      DbTables.cropDiseaseRecords,
      'follow_up_at TEXT',
    );

    await _addColumnIfMissing(
      db,
      DbTables.harvestRecords,
      "unit_name TEXT NOT NULL DEFAULT 'kg'",
    );
    await _addColumnIfMissing(
      db,
      DbTables.harvestRecords,
      'expected_yield_kg REAL',
    );
    await _addColumnIfMissing(
      db,
      DbTables.harvestRecords,
      'marketable_quantity REAL',
    );
    await _addColumnIfMissing(
      db,
      DbTables.harvestRecords,
      'recoverable_waste_kg REAL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      DbTables.harvestRecords,
      'unusable_waste_kg REAL DEFAULT 0',
    );

    await _addColumnIfMissing(
      db,
      DbTables.farmingTasks,
      'is_archived INTEGER NOT NULL DEFAULT 0',
    );
  }

  /// Non-destructive v3 -> v4 migration adding Phase 9 Waste-to-Wealth and
  /// Produce Marketplace fields while preserving existing local records.
  static Future<void> _migrateV3ToV4(Database db) async {
    await _addColumnIfMissing(db, DbTables.produceListings, "unit_name TEXT NOT NULL DEFAULT 'kg'");
    await _addColumnIfMissing(db, DbTables.produceListings, 'harvest_date TEXT');
    await _addColumnIfMissing(db, DbTables.produceListings, 'available_from TEXT');
    await _addColumnIfMissing(db, DbTables.produceListings, 'description TEXT');
    await _addColumnIfMissing(db, DbTables.produceListings, 'photo_path TEXT');

    await _addColumnIfMissing(db, DbTables.wasteListings, 'crop_record_id TEXT');
    await _addColumnIfMissing(db, DbTables.wasteListings, 'title TEXT');
    await _addColumnIfMissing(db, DbTables.wasteListings, "unit_name TEXT NOT NULL DEFAULT 'kg'");
    await _addColumnIfMissing(db, DbTables.wasteListings, 'recoverable_quantity REAL');
    await _addColumnIfMissing(db, DbTables.wasteListings, 'waste_condition TEXT');
    await _addColumnIfMissing(db, DbTables.wasteListings, "contamination_status TEXT NOT NULL DEFAULT 'unknown'");
    await _addColumnIfMissing(db, DbTables.wasteListings, 'available_from TEXT');
    await _addColumnIfMissing(db, DbTables.wasteListings, 'description TEXT');
    await _addColumnIfMissing(db, DbTables.wasteListings, 'photo_path TEXT');
  }

  /// Non-destructive v4 -> v5 migration adding local Farmer Community tables.
  static Future<void> _migrateV4ToV5(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.communityPosts} (
        id TEXT PRIMARY KEY,
        author_name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'general',
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        is_reported INTEGER NOT NULL DEFAULT 0,
        owner_id TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        last_synced_at TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.communityComments} (
        id TEXT PRIMARY KEY,
        post_id TEXT NOT NULL,
        author_name TEXT NOT NULL,
        body TEXT NOT NULL,
        owner_id TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        last_synced_at TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  /// Non-destructive v5 -> v6 migration adding normalized AGMARKNET mandi
  /// fields, price alerts, YouTube video metadata cache, and dynamic scheme fields.
  static Future<void> _migrateV5ToV6(Database db) async {
    await _addColumnIfMissing(db, DbTables.mandiPriceCache, 'variety TEXT');
    await _addColumnIfMissing(db, DbTables.mandiPriceCache, 'grade TEXT');
    await _addColumnIfMissing(db, DbTables.mandiPriceCache, 'district TEXT');
    await _addColumnIfMissing(db, DbTables.mandiPriceCache, 'reported_date TEXT');
    await _addColumnIfMissing(
      db,
      DbTables.mandiPriceCache,
      "source_label TEXT NOT NULL DEFAULT 'agmarknet_api'",
    );

    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'department TEXT');
    await _addColumnIfMissing(
      db,
      DbTables.governmentSchemes,
      "central_or_state TEXT NOT NULL DEFAULT 'central'",
    );
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'applicable_states TEXT');
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'required_documents TEXT');
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'application_process TEXT');
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'application_start_date TEXT');
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'application_deadline TEXT');
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'official_application_url TEXT');
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'source_url TEXT');
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'publication_date TEXT');
    await _addColumnIfMissing(db, DbTables.governmentSchemes, 'last_verified_date TEXT');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.mandiPriceAlerts} (
        id TEXT PRIMARY KEY,
        owner_id TEXT NOT NULL,
        commodity TEXT NOT NULL,
        market_name TEXT,
        target_price_paise INTEGER,
        change_threshold_pct REAL,
        is_active INTEGER NOT NULL DEFAULT 1,
        last_triggered_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbTables.youtubeVideoCache} (
        id TEXT PRIMARY KEY,
        video_id TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        thumbnail_url TEXT NOT NULL,
        channel_name TEXT NOT NULL,
        published_at TEXT NOT NULL,
        video_url TEXT NOT NULL,
        duration TEXT,
        language_code TEXT NOT NULL DEFAULT 'en',
        query_tag TEXT NOT NULL,
        is_credible_institution INTEGER NOT NULL DEFAULT 0,
        fetched_at TEXT NOT NULL,
        expires_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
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
