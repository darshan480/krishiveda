import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/services/farm_context_service.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/errors/database_exceptions.dart';
import 'package:krishiveda/core/utils/area_converter.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/sync_queue_item.dart';
import 'package:krishiveda/data/models/task_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/repositories/sqlite_crop_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_finance_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_soil_water_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_sync_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_task_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

void main() {
  sqfliteFfiInit();
  const Uuid uuid = Uuid();

  late Directory tempDir;
  late String dbPath;
  late SqliteDatabaseService dbService;
  late SqliteUserRepository userRepo;
  late SqliteFarmRepository farmRepo;
  late SqlitePlotRepository plotRepo;
  late SqliteSoilAndWaterRepository soilWaterRepo;
  late SqliteCropRepository cropRepo;
  late SqliteTaskRepository taskRepo;
  late SqliteFinanceRepository financeRepo;
  late SqliteSyncRepository syncRepo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('krishiveda_p5_');
    dbPath = p.join(tempDir.path, 'phase5.db');
    dbService = SqliteDatabaseService.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: dbPath,
    );
    await dbService.initialize();

    userRepo = SqliteUserRepository(dbService);
    farmRepo = SqliteFarmRepository(dbService);
    plotRepo = SqlitePlotRepository(dbService);
    soilWaterRepo = SqliteSoilAndWaterRepository(dbService);
    cropRepo = SqliteCropRepository(dbService);
    taskRepo = SqliteTaskRepository(dbService);
    financeRepo = SqliteFinanceRepository(dbService);
    syncRepo = SqliteSyncRepository(dbService);
  });

  tearDown(() async {
    await dbService.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<UserModel> seedUser(String email) async {
    final String id = uuid.v4();
    final UserModel user = UserModel(
      id: id,
      ownerId: id,
      fullName: 'Test Farmer',
      email: email,
    );
    return userRepo.createUser(user);
  }

  test('AreaConverter converts acres, hectares, sqm, and guntha accurately', () {
    expect(AreaConverter.convert(1, 'hectare', 'acre'), closeTo(2.47105, 0.01));
    expect(AreaConverter.convert(40, 'guntha', 'acre'), closeTo(1.0, 0.01));
    expect(AreaConverter.toSqMeters(1, 'sqm'), closeTo(1.0, 0.001));
  });

  test('Multiple farms, plots, area validation, soil, water & persistence', () async {
    final UserModel farmer = await seedUser('farmer1@krishiveda.test');

    final Farm f1 = await farmRepo.createFarm(
      Farm(
        ownerId: farmer.id,
        name: 'North River Farm',
        locationName: 'Niphad',
        state: 'Maharashtra',
        district: 'Nashik',
        totalArea: 4.0,
        areaUnit: 'acre',
        farmingMethod: 'organic',
        ownershipType: 'owned',
      ),
    );
    final Farm f2 = await farmRepo.createFarm(
      Farm(
        ownerId: farmer.id,
        name: 'East Hill Farm',
        locationName: 'Sinnar',
        totalArea: 2.0,
        areaUnit: 'hectare',
      ),
    );

    final List<Farm> farms = await farmRepo.listByOwner(farmer.id);
    expect(farms.length, 2);

    // Edit farm
    await farmRepo.updateFarm(f2.copyWith(name: 'East Hill Organic Farm'));
    final Farm? reloaded = await farmRepo.findById(f2.id, ownerId: farmer.id);
    expect(reloaded?.name, 'East Hill Organic Farm');

    // Valid plot (2 acres)
    await plotRepo.createPlot(
      FarmPlot(
        ownerId: farmer.id,
        farmId: f1.id,
        name: 'Plot A',
        area: 2.0,
        areaUnit: 'acre',
      ),
    );

    // Exceeding farm area (3 more acres > 4 total) must fail
    await expectLater(
      () => plotRepo.createPlot(
        FarmPlot(
          ownerId: farmer.id,
          farmId: f1.id,
          name: 'Plot Oversize',
          area: 3.0,
          areaUnit: 'acre',
        ),
      ),
      throwsA(isA<ValidationException>()),
    );

    // Soil validation & persistence
    expect(
      () => SoilProfile(
        ownerId: farmer.id,
        farmId: f1.id,
        soilType: 'Black soil',
        ph: 15.0,
      ).validate(),
      throwsA(isA<ValidationException>()),
    );

    await soilWaterRepo.saveSoilProfile(
      SoilProfile(
        ownerId: farmer.id,
        farmId: f1.id,
        soilType: 'Black soil',
        ph: 6.8,
        nitrogenKgHa: 180,
      ),
    );
    await soilWaterRepo.saveWaterSource(
      WaterSource(
        ownerId: farmer.id,
        farmId: f1.id,
        sourceType: 'borewell',
        availabilityStatus: 'seasonal',
      ),
    );
    await soilWaterRepo.saveIrrigationProfile(
      IrrigationProfile(
        ownerId: farmer.id,
        farmId: f1.id,
        method: 'drip',
        waterUsageLiters: 1200,
      ),
    );

    // Reopen DB to verify offline persistence
    await dbService.close();
    dbService = SqliteDatabaseService.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: dbPath,
    );
    await dbService.initialize();
    final SqliteFarmRepository reopenedFarmRepo = SqliteFarmRepository(dbService);
    final SqliteSoilAndWaterRepository reopenedSwRepo =
        SqliteSoilAndWaterRepository(dbService);

    expect((await reopenedFarmRepo.listByOwner(farmer.id)).length, 2);
    expect(
      (await reopenedSwRepo.listSoilProfilesByFarm(f1.id, ownerId: farmer.id))
          .first
          .ph,
      6.8,
    );
    expect(
      (await reopenedSwRepo.listWaterSourcesByFarm(f1.id, ownerId: farmer.id))
          .length,
      1,
    );
    expect(
      (await reopenedSwRepo.listIrrigationProfilesByFarm(
        f1.id,
        ownerId: farmer.id,
      ))
          .first
          .method,
      'drip',
    );
  });

  test('Crop lifecycle, date/harvest validation, growth, disease, tasks, ownership & sync', () async {
    final UserModel ownerA = await seedUser('a@krishiveda.test');
    final UserModel ownerB = await seedUser('b@krishiveda.test');

    final Farm farmA = await farmRepo.createFarm(
      Farm(
        ownerId: ownerA.id,
        name: 'Farm A',
        locationName: 'Pune',
        totalArea: 5,
        areaUnit: 'acre',
      ),
    );
    final FarmPlot plotA = await plotRepo.createPlot(
      FarmPlot(
        ownerId: ownerA.id,
        farmId: farmA.id,
        name: 'Plot 1',
        area: 2,
        areaUnit: 'acre',
      ),
    );

    // Date validation: harvest < sowing
    expect(
      () => CropRecord(
        ownerId: ownerA.id,
        farmId: farmA.id,
        plotId: plotA.id,
        cropName: 'Soybean',
        sowingDate: DateTime(2026, 6, 15),
        expectedHarvestDate: DateTime(2026, 6, 1),
      ).validate(),
      throwsA(isA<ValidationException>()),
    );

    final CropRecord crop = await cropRepo.createCropRecord(
      CropRecord(
        ownerId: ownerA.id,
        farmId: farmA.id,
        plotId: plotA.id,
        cropName: 'Soybean',
        variety: 'JS-335',
        sowingDate: DateTime(2026, 6, 15),
        expectedHarvestDate: DateTime(2026, 10, 10),
        season: 'kharif',
        growthStage: 'vegetative',
      ),
    );

    await cropRepo.addGrowthRecord(
      CropGrowthRecord(
        ownerId: ownerA.id,
        cropRecordId: crop.id,
        growthStage: 'flowering',
        plantCondition: 'Healthy',
        heightCm: 42.5,
      ),
    );
    await cropRepo.addDiseaseRecord(
      CropDiseaseRecord(
        ownerId: ownerA.id,
        cropRecordId: crop.id,
        diseaseName: 'Leaf Spot',
        symptoms: 'Small dark spots',
      ),
    );
    await cropRepo.addTreatmentRecord(
      CropTreatmentRecord(
        ownerId: ownerA.id,
        cropRecordId: crop.id,
        treatmentType: 'organic',
        inputName: 'Neem Oil',
      ),
    );

    // Harvest validation: marketable + waste > quantityKg
    expect(
      () => HarvestRecord(
        ownerId: ownerA.id,
        cropRecordId: crop.id,
        harvestedAt: DateTime(2026, 10, 12),
        quantityKg: 100,
        marketableQuantity: 80,
        recoverableWasteKg: 25,
      ).validate(),
      throwsA(isA<ValidationException>()),
    );

    await cropRepo.addHarvestRecord(
      HarvestRecord(
        ownerId: ownerA.id,
        cropRecordId: crop.id,
        harvestedAt: DateTime(2026, 10, 12),
        quantityKg: 100,
        marketableQuantity: 85,
        recoverableWasteKg: 10,
        unusableWasteKg: 5,
      ),
    );

    // Task lifecycle
    final FarmingTask task = await taskRepo.createTask(
      FarmingTask(
        ownerId: ownerA.id,
        farmId: farmA.id,
        title: 'Inspect drip lines',
        category: 'irrigation',
        priority: TaskPriority.high,
        dueAt: DateTime.now(),
      ),
    );
    await taskRepo.updateTask(
      task.copyWith(status: TaskStatus.completed, completedAt: DateTime.now()),
    );

    // Ownership isolation: ownerB cannot see or add to ownerA's farm/crop
    expect(await farmRepo.findById(farmA.id, ownerId: ownerB.id), isNull);
    expect(
      await cropRepo.listGrowthRecordsForCrop(crop.id, ownerId: ownerB.id),
      isEmpty,
    );
    await expectLater(
      () => plotRepo.createPlot(
        FarmPlot(
          ownerId: ownerB.id,
          farmId: farmA.id,
          name: 'Intruder Plot',
          area: 1,
        ),
      ),
      throwsA(isA<AppDatabaseException>()),
    );

    // Sync queue has pending entries
    final List<SyncQueueItem> pendingSync = await syncRepo.listPending();
    expect(pendingSync, isNotEmpty);

    // Agent context generation + missing data indicators
    final FarmContextService contextService = FarmContextService(
      userRepository: userRepo,
      farmRepository: farmRepo,
      plotRepository: plotRepo,
      soilAndWaterRepository: soilWaterRepo,
      cropRepository: cropRepo,
      taskRepository: taskRepo,
      financeRepository: financeRepo,
    );
    final DigitalFarmContextBundle bundle = await contextService.buildContext(
      userId: ownerA.id,
      activeRoleId: 'farmer',
      isOffline: true,
    );
    expect(bundle.agentContext.farmContext?.farmId, farmA.id);
    expect(bundle.agentContext.cropContext?.cropName, 'Soybean');
    expect(bundle.harvestHistory.length, 1);
    expect(bundle.missingDataFields, contains('soil_profile'));
    expect(bundle.missingDataFields, contains('water_sources'));
  });
}
