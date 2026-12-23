import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/errors/database_exceptions.dart';
import 'package:krishiveda/data/models/agent_model.dart';
import 'package:krishiveda/data/models/base_entity.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/finance_model.dart';
import 'package:krishiveda/data/models/sync_queue_item.dart';
import 'package:krishiveda/data/models/task_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/models/user_role.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_activity_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_crop_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_finance_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_sync_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_task_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';

import 'test_db_helper.dart';

void main() {
  late SqliteDatabaseService dbService;
  late SqliteUserRepository userRepo;
  late SqliteFarmRepository farmRepo;
  late SqlitePlotRepository plotRepo;
  late SqliteCropRepository cropRepo;
  late SqliteFinanceRepository financeRepo;
  late SqliteTaskRepository taskRepo;
  late SqliteAgentActivityRepository agentRepo;
  late SqliteSyncRepository syncRepo;

  setUp(() async {
    dbService = await openInMemoryTestDb();
    userRepo = SqliteUserRepository(dbService);
    farmRepo = SqliteFarmRepository(dbService);
    plotRepo = SqlitePlotRepository(dbService);
    cropRepo = SqliteCropRepository(dbService);
    financeRepo = SqliteFinanceRepository(dbService);
    taskRepo = SqliteTaskRepository(dbService);
    agentRepo = SqliteAgentActivityRepository(dbService);
    syncRepo = SqliteSyncRepository(dbService);
  });

  tearDown(() async {
    await dbService.close();
  });

  test('Multi-role user, multiple farms/plots, and crop lifecycle CRUD work',
      () async {
    final UserModel farmer = await userRepo.createUser(
      UserModel(
        fullName: 'Arjun Verma',
        phone: '+919876543210',
        primaryRole: UserRole.farmer,
      ),
      initialRoles: <UserRole>[UserRole.farmer, UserRole.buyer],
    );

    final List<UserRoleAssignment> roles =
        await userRepo.getRolesForUser(farmer.id);
    expect(roles.length, 2);
    expect(
      roles.map((UserRoleAssignment r) => r.role).toSet(),
      <UserRole>{UserRole.farmer, UserRole.buyer},
    );

    await userRepo.saveFarmerProfile(
      FarmerProfile(
        userId: farmer.id,
        experienceYears: 12,
        primaryFarmingType: 'Mixed Organic',
        district: 'Vidisha',
        state: 'Madhya Pradesh',
      ),
    );
    final FarmerProfile? profile = await userRepo.getFarmerProfile(farmer.id);
    expect(profile?.district, 'Vidisha');

    final Farm farmA = await farmRepo.createFarm(
      Farm(
        ownerId: farmer.id,
        name: 'Riverbank Farm',
        locationName: 'Vidisha North',
        totalArea: 5.0,
      ),
    );
    final Farm farmB = await farmRepo.createFarm(
      Farm(
        ownerId: farmer.id,
        name: 'Hilltop Orchard',
        locationName: 'Vidisha South',
        totalArea: 3.5,
      ),
    );

    final List<Farm> farms = await farmRepo.listByOwner(farmer.id);
    expect(farms.length, 2);
    expect(await farmRepo.searchByOwner(farmer.id, 'Orchard'), hasLength(1));

    final FarmPlot plot1 = await plotRepo.createPlot(
      FarmPlot(
        ownerId: farmer.id,
        farmId: farmA.id,
        name: 'Plot A1',
        area: 2.5,
        soilType: 'Black Cotton',
        soilPh: 6.8,
        irrigationMethod: 'Drip',
      ),
    );
    await plotRepo.createPlot(
      FarmPlot(
        ownerId: farmer.id,
        farmId: farmA.id,
        name: 'Plot A2',
        area: 2.5,
      ),
    );
    await plotRepo.createPlot(
      FarmPlot(
        ownerId: farmer.id,
        farmId: farmB.id,
        name: 'Plot B1',
        area: 3.5,
      ),
    );

    expect(
      await plotRepo.listByFarm(farmA.id, ownerId: farmer.id),
      hasLength(2),
    );
    expect(await plotRepo.listByOwner(farmer.id), hasLength(3));

    final CropRecord crop = await cropRepo.createCropRecord(
      CropRecord(
        ownerId: farmer.id,
        farmId: farmA.id,
        plotId: plot1.id,
        cropName: 'Soybean',
        variety: 'JS-9560',
        sowingDate: DateTime.utc(2026, 6, 20),
        expectedHarvestDate: DateTime.utc(2026, 10, 5),
      ),
    );

    final CropDiseaseRecord disease = await cropRepo.addDiseaseRecord(
      CropDiseaseRecord(
        ownerId: farmer.id,
        cropRecordId: crop.id,
        diseaseName: 'Yellow Mosaic',
        severity: 'mild',
      ),
    );
    await cropRepo.addTreatmentRecord(
      CropTreatmentRecord(
        ownerId: farmer.id,
        cropRecordId: crop.id,
        diseaseRecordId: disease.id,
        treatmentType: 'organic',
        inputName: 'Neem oil spray',
        dosage: '3 ml/L',
      ),
    );

    expect(
      await cropRepo.listDiseasesForCrop(crop.id, ownerId: farmer.id),
      hasLength(1),
    );
    expect(
      await cropRepo.listTreatmentsForCrop(crop.id, ownerId: farmer.id),
      hasLength(1),
    );

    final CropRecord updatedCrop =
        await cropRepo.updateCropRecord(crop.copyWith(growthStage: 'podding'));
    expect(updatedCrop.growthStage, 'podding');
    expect(updatedCrop.version, 2);
  });

  test('Finance paise totals, tasks, agent activity, and ownership isolation',
      () async {
    final UserModel ownerA =
        await userRepo.createUser(UserModel(fullName: 'Owner A'));
    final UserModel ownerB =
        await userRepo.createUser(UserModel(fullName: 'Owner B'));

    final Farm farmA = await farmRepo.createFarm(
      Farm(
        ownerId: ownerA.id,
        name: 'Owner A Farm',
        locationName: 'Surat',
        totalArea: 2.0,
      ),
    );

    await financeRepo.createExpense(
      ExpenseRecord(
        ownerId: ownerA.id,
        farmId: farmA.id,
        category: 'fertilizer',
        description: 'DAP 50kg bag',
        amountPaise: 135050,
        incurredAt: DateTime.utc(2026, 7, 1),
      ),
    );
    await financeRepo.createIncome(
      IncomeRecord(
        ownerId: ownerA.id,
        farmId: farmA.id,
        sourceType: 'produce_sale',
        description: 'Tomato harvest sale',
        quantityKg: 200,
        amountPaise: 640000,
        receivedAt: DateTime.utc(2026, 8, 12),
      ),
    );

    expect(
      await financeRepo.totalExpensesPaiseByFarm(farmA.id, ownerId: ownerA.id),
      135050,
    );
    expect(
      await financeRepo.totalIncomePaiseByFarm(farmA.id, ownerId: ownerA.id),
      640000,
    );

    final FarmingTask task = await taskRepo.createTask(
      FarmingTask(
        ownerId: ownerA.id,
        farmId: farmA.id,
        title: 'Inspect drip lines',
        priority: TaskPriority.high,
        dueAt: DateTime.utc(2026, 7, 2, 6, 0),
      ),
    );
    expect(await taskRepo.searchByOwner(ownerA.id, 'drip'), hasLength(1));

    final AgentActivity activity = await agentRepo.logActivity(
      AgentActivity(
        ownerId: ownerA.id,
        agentId: 'weather_and_water',
        triggerType: 'scheduled_check',
        farmId: farmA.id,
        recommendation: 'Delay irrigation by 24 hours due to forecast rain.',
        decisionSummary: 'Soil moisture adequate + rain probability > 70%',
        requiresUserApproval: false,
      ),
    );
    final AgentActivity updatedActivity = await agentRepo.updateActivityStatus(
      activity.id,
      ownerId: ownerA.id,
      actionStatus: 'acknowledged',
    );
    expect(updatedActivity.actionStatus, 'acknowledged');

    // Ownership isolation checks: Owner B cannot read or mutate Owner A data.
    expect(await farmRepo.findById(farmA.id, ownerId: ownerB.id), isNull);
    expect(await farmRepo.listByOwner(ownerB.id), isEmpty);
    expect(
      await financeRepo.totalExpensesPaiseByFarm(farmA.id, ownerId: ownerB.id),
      0,
    );
    expect(await taskRepo.findById(task.id, ownerId: ownerB.id), isNull);
    expect(await agentRepo.listByOwner(ownerB.id), isEmpty);
    await expectLater(
      taskRepo.updateTask(
        FarmingTask(
          id: task.id,
          ownerId: ownerB.id,
          farmId: farmA.id,
          title: 'Hijacked',
          dueAt: DateTime.now(),
        ),
      ),
      throwsA(isA<AppDatabaseException>()),
    );
  });

  test('Sync queue records mutations atomically and tracks retry/conflict/sync',
      () async {
    final UserModel user =
        await userRepo.createUser(UserModel(fullName: 'Sync Tester'));
    final Farm farm = await farmRepo.createFarm(
      Farm(
        ownerId: user.id,
        name: 'Sync Farm',
        locationName: 'Jaipur',
        totalArea: 4.0,
      ),
    );
    await farmRepo.updateFarm(farm.copyWith(name: 'Sync Farm Updated'));
    await farmRepo.deleteFarm(farm.id, ownerId: user.id);

    // Deleted farm no longer appears in active queries.
    expect(await farmRepo.findById(farm.id, ownerId: user.id), isNull);

    final List<SyncQueueItem> pending =
        await syncRepo.listPending(ownerId: user.id);
    // user + user_role + farm(create) + farm(update) + farm(delete) = 5 items
    expect(pending.length, 5);
    expect(
      pending.where((SyncQueueItem i) => i.entityId == farm.id).map(
            (SyncQueueItem i) => i.operationType,
          ),
      <SyncOperationType>[
        SyncOperationType.create,
        SyncOperationType.update,
        SyncOperationType.delete,
      ],
    );

    final SyncQueueItem first = pending.first;
    await syncRepo.markFailed(first.id, 'Network offline');
    final List<SyncQueueItem> failed =
        await syncRepo.listByStatus(SyncStatus.failed, ownerId: user.id);
    expect(failed.single.retryCount, 1);
    expect(failed.single.lastError, 'Network offline');

    await syncRepo.markConflict(pending[1].id, 'Remote version mismatch');
    expect(
      await syncRepo.listByStatus(SyncStatus.conflict, ownerId: user.id),
      hasLength(1),
    );

    await syncRepo.markSynced(pending[2].id);
    await syncRepo.purgeSynced();
    expect(
      await syncRepo.listByStatus(SyncStatus.synced, ownerId: user.id),
      isEmpty,
    );
  });
}
