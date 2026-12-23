import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/core/database/database_constants.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/errors/database_exceptions.dart';
import 'package:krishiveda/core/utils/uuid_generator.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_sync_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_db_helper.dart';

void main() {
  test('Database initializes, enforces foreign keys, and creates all tables',
      () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    expect(dbService.isInitialized, isTrue);
    final Database db = await dbService.database;

    final List<Map<String, Object?>> fkRows =
        await db.rawQuery('PRAGMA foreign_keys');
    expect(fkRows.first['foreign_keys'], 1);

    final List<Map<String, Object?>> tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final Set<String> tableNames =
        tables.map((Map<String, Object?> r) => r['name']! as String).toSet();

    final List<String> expectedTables = <String>[
      DbTables.users,
      DbTables.userRoles,
      DbTables.farmerProfiles,
      DbTables.workerProfiles,
      DbTables.buyerProfiles,
      DbTables.sellerProfiles,
      DbTables.equipmentProviderProfiles,
      DbTables.coldStorageProviderProfiles,
      DbTables.expertProfiles,
      DbTables.farms,
      DbTables.farmPlots,
      DbTables.soilProfiles,
      DbTables.waterSources,
      DbTables.irrigationProfiles,
      DbTables.crops,
      DbTables.cropRecords,
      DbTables.cropGrowthRecords,
      DbTables.cropDiseaseRecords,
      DbTables.cropTreatmentRecords,
      DbTables.harvestRecords,
      DbTables.expenseRecords,
      DbTables.incomeRecords,
      DbTables.loanRecords,
      DbTables.emiRecords,
      DbTables.farmingTasks,
      DbTables.taskSchedules,
      DbTables.workerAssignments,
      DbTables.irrigationSchedules,
      DbTables.produceListings,
      DbTables.wasteListings,
      DbTables.buyerRequirements,
      DbTables.equipmentListings,
      DbTables.coldStorageListings,
      DbTables.marketplaceRequests,
      DbTables.agentActivities,
      DbTables.agentRecommendations,
      DbTables.agentActions,
      DbTables.agentExecutionLogs,
      DbTables.notificationRecords,
      DbTables.weatherCache,
      DbTables.mandiPriceCache,
      DbTables.governmentSchemes,
      DbTables.insuranceRecords,
      DbTables.sustainabilityRecords,
      DbTables.syncQueueItems,
      DbTables.userPreferences,
    ];

    for (final String table in expectedTables) {
      expect(tableNames, contains(table), reason: 'Missing table $table');
    }
  });

  test('Foreign key enforcement blocks orphan farm plot insertion', () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final SqlitePlotRepository plotRepo = SqlitePlotRepository(dbService);
    final FarmPlot orphanPlot = FarmPlot(
      ownerId: UuidGenerator.v4(),
      farmId: UuidGenerator.v4(),
      name: 'Orphan Plot',
      area: 1.5,
    );

    await expectLater(
      plotRepo.createPlot(orphanPlot),
      throwsA(isA<AppDatabaseException>()),
    );
  });

  test('Transaction rollback leaves database and sync queue unchanged', () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final SqliteUserRepository userRepo = SqliteUserRepository(dbService);
    final SqliteFarmRepository farmRepo = SqliteFarmRepository(dbService);
    final SqliteSyncRepository syncRepo = SqliteSyncRepository(dbService);

    final UserModel user = await userRepo.createUser(
      UserModel(fullName: 'Ramesh Patel'),
    );
    final int initialPending = await syncRepo.countPending(ownerId: user.id);

    final Farm validFarm = Farm(
      ownerId: user.id,
      name: 'Rolled Back Farm',
      locationName: 'Nashik',
      totalArea: 3.0,
    );

    await expectLater(
      dbService.runInTransaction((Transaction txn) async {
        await txn.insert(DbTables.farms, validFarm.toMap());
        throw StateError('Simulated mid-transaction failure');
      }),
      throwsA(isA<AppDatabaseException>()),
    );

    expect(await farmRepo.listByOwner(user.id), isEmpty);
    expect(await syncRepo.countPending(ownerId: user.id), initialPending);
  });

  test('Data persists after closing and reopening SQLite database file',
      () async {
    final Directory tempDir = await createTempDbDir();
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final SqliteDatabaseService firstSession = await openFileTestDb(tempDir);
    final SqliteUserRepository firstUserRepo =
        SqliteUserRepository(firstSession);
    final SqliteFarmRepository firstFarmRepo =
        SqliteFarmRepository(firstSession);

    final UserModel createdUser = await firstUserRepo.createUser(
      UserModel(fullName: 'Sita Devi', preferredLanguage: 'hi'),
    );
    final Farm createdFarm = await firstFarmRepo.createFarm(
      Farm(
        ownerId: createdUser.id,
        name: 'Green Valley Plot',
        locationName: 'Indore',
        totalArea: 4.5,
      ),
    );
    await firstSession.close();

    final SqliteDatabaseService reopenedSession = await openFileTestDb(tempDir);
    addTearDown(reopenedSession.close);

    final SqliteUserRepository reopenedUserRepo =
        SqliteUserRepository(reopenedSession);
    final SqliteFarmRepository reopenedFarmRepo =
        SqliteFarmRepository(reopenedSession);

    final UserModel? loadedUser =
        await reopenedUserRepo.findById(createdUser.id);
    final Farm? loadedFarm = await reopenedFarmRepo.findById(
      createdFarm.id,
      ownerId: createdUser.id,
    );

    expect(loadedUser, isNotNull);
    expect(loadedUser!.fullName, 'Sita Devi');
    expect(loadedUser.preferredLanguage, 'hi');
    expect(loadedFarm, isNotNull);
    expect(loadedFarm!.name, 'Green Valley Plot');
    expect(loadedFarm.totalArea, 4.5);
  });
}
