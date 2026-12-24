import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/base/agent_interface.dart';
import 'package:krishiveda/agents/contracts/agent_contexts.dart';
import 'package:krishiveda/agents/orchestrator/agent_registry.dart';
import 'package:krishiveda/agents/orchestrator/approval_manager.dart';
import 'package:krishiveda/agents/orchestrator/execution_history_service.dart';
import 'package:krishiveda/agents/orchestrator/master_ai_orchestrator.dart';
import 'package:krishiveda/agents/orchestrator/tool_registry.dart';
import 'package:krishiveda/agents/services/farm_context_service.dart';
import 'package:krishiveda/agents/specialized/crop_intelligence_agent.dart';
import 'package:krishiveda/agents/specialized/farm_operations_agent.dart';
import 'package:krishiveda/agents/specialized/finance_risk_agent.dart';
import 'package:krishiveda/agents/specialized/market_trade_agent.dart';
import 'package:krishiveda/agents/specialized/resource_sustainability_agent.dart';
import 'package:krishiveda/agents/specialized/specialized_agent_registry_factory.dart';
import 'package:krishiveda/agents/specialized/weather_water_agent.dart';
import 'package:krishiveda/core/database/database_constants.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/finance_model.dart';
import 'package:krishiveda/data/models/supporting_models.dart';
import 'package:krishiveda/data/models/task_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_activity_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_audit_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_crop_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_finance_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_notification_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_soil_water_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_task_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_weather_cache_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

void main() {
  sqfliteFfiInit();
  const Uuid uuid = Uuid();

  late Directory tempDir;
  late SqliteDatabaseService dbService;
  late SqliteUserRepository userRepo;
  late SqliteFarmRepository farmRepo;
  late SqlitePlotRepository plotRepo;
  late SqliteSoilAndWaterRepository soilWaterRepo;
  late SqliteCropRepository cropRepo;
  late SqliteTaskRepository taskRepo;
  late SqliteFinanceRepository financeRepo;
  late SqliteAgentActivityRepository activityRepo;
  late SqliteAgentAuditRepository auditRepo;
  late ApprovalManager approvalManager;
  late ExecutionHistoryService historyService;
  late MasterAiOrchestrator orchestrator;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('krishiveda_p7_');
    dbService = SqliteDatabaseService.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDir.path, 'phase7.db'),
    );
    await dbService.initialize();

    userRepo = SqliteUserRepository(dbService);
    farmRepo = SqliteFarmRepository(dbService);
    plotRepo = SqlitePlotRepository(dbService);
    soilWaterRepo = SqliteSoilAndWaterRepository(dbService);
    cropRepo = SqliteCropRepository(dbService);
    taskRepo = SqliteTaskRepository(dbService);
    financeRepo = SqliteFinanceRepository(dbService);
    activityRepo = SqliteAgentActivityRepository(dbService);
    auditRepo = SqliteAgentAuditRepository(dbService);

    final ToolExecutor toolExecutor = ToolExecutor(
      createDefaultToolRegistry(
        farmRepository: farmRepo,
        plotRepository: plotRepo,
        cropRepository: cropRepo,
        taskRepository: taskRepo,
        financeRepository: financeRepo,
        agentActivityRepository: activityRepo,
        agentAuditRepository: auditRepo,
        notificationRepository: SqliteNotificationRepository(dbService),
        weatherCacheRepository: SqliteWeatherCacheRepository(dbService),
      ),
    );
    approvalManager = ApprovalManager(
      auditRepository: auditRepo,
      activityRepository: activityRepo,
      toolExecutor: toolExecutor,
    );
    historyService = ExecutionHistoryService(
      activityRepository: activityRepo,
      auditRepository: auditRepo,
    );
    orchestrator = MasterAiOrchestrator(
      farmContextService: FarmContextService(
        userRepository: userRepo,
        farmRepository: farmRepo,
        plotRepository: plotRepo,
        soilAndWaterRepository: soilWaterRepo,
        cropRepository: cropRepo,
        taskRepository: taskRepo,
        financeRepository: financeRepo,
      ),
      agentRegistry: createPopulatedAgentRegistry(),
      toolExecutor: toolExecutor,
      approvalManager: approvalManager,
      historyService: historyService,
    );
  });

  tearDown(() async {
    await dbService.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<UserModel> seedUser(String email) async {
    final String id = uuid.v4();
    return userRepo.createUser(
      UserModel(id: id, ownerId: id, fullName: 'Darshan', email: email),
    );
  }

  test('All 6 specialized agents are registered and executable', () {
    final AgentRegistry registry = createPopulatedAgentRegistry();
    expect(registry.listAll().length, 6);
    for (final AgentDescriptor d in registry.listAll()) {
      expect(d.isImplemented, true);
      expect(d.isAvailable, true);
    }
  });

  test('CropIntelligenceAgent: suitability, rotation, disease risk & missing data', () async {
    final CropIntelligenceAgent agent = CropIntelligenceAgent();
    final AgentResult suitResult = await agent.evaluate(
      const AgentContext(
        requestId: 'r1',
        activeRoleIds: <String>['farmer'],
        isOffline: true,
        farmContext: FarmContext(
          farmId: 'f1',
          farmName: 'Black Soil Farm',
          locationName: 'Nashik',
          totalArea: 4,
          areaUnit: 'acre',
          soilType: 'Black soil',
          soilPh: 6.8,
        ),
        metadata: <String, Object?>{'primaryIntent': 'crop_recommendation'},
      ),
    );
    expect(suitResult.summary, contains('Soybean'));
    expect(suitResult.isOfflineGenerated, true);

    final AgentResult rotResult = await agent.evaluate(
      AgentContext(
        requestId: 'r2',
        activeRoleIds: const <String>['farmer'],
        isOffline: true,
        cropContext: CropContext(
          cropRecordId: 'c1',
          farmId: 'f1',
          plotId: 'p1',
          cropName: 'Wheat',
          sowingDateUtc: DateTime(2026, 11, 1),
          growthStage: 'seedling',
          previousCropName: 'Soybean',
        ),
        metadata: const <String, Object?>{'primaryIntent': 'crop_rotation'},
      ),
    );
    expect(rotResult.summary, contains('Wheat'));

    final AgentResult diseaseRisk = await agent.evaluate(
      AgentContext(
        requestId: 'r3',
        activeRoleIds: const <String>['farmer'],
        isOffline: true,
        cropContext: CropContext(
          cropRecordId: 'c1',
          farmId: 'f1',
          plotId: 'p1',
          cropName: 'Tomato',
          sowingDateUtc: DateTime(2026, 7, 1),
          growthStage: 'flowering',
          recentDiseaseNames: const <String>['Leaf Spot'],
        ),
        metadata: const <String, Object?>{
          'primaryIntent': 'crop_disease_assistance',
        },
      ),
    );
    expect(diseaseRisk.summary, contains('not a confirmed diagnosis'));
    expect(diseaseRisk.contributingFactors.join(' '), contains('Leaf Spot'));
  });

  test('WeatherWaterAgent handles rainfall postponement & stale weather honestly', () async {
    final WeatherWaterAgent agent = WeatherWaterAgent();
    final AgentResult rainRes = await agent.evaluate(
      AgentContext(
        requestId: 'w1',
        activeRoleIds: const <String>['farmer'],
        isOffline: true,
        farmContext: const FarmContext(
          farmId: 'f1',
          farmName: 'Nashik Farm',
          locationName: 'Nashik',
          totalArea: 3,
          areaUnit: 'acre',
          irrigationMethod: 'drip',
        ),
        weatherContext: WeatherContext(
          locationKey: 'Nashik',
          rainfallMm: 22.5,
          humidityPct: 85,
          fetchedAtUtc: DateTime.now().toUtc(),
          isStale: false,
        ),
      ),
    );
    expect(rainRes.summary, contains('Postpone irrigation'));
    expect(rainRes.requiresUserApproval, true);

    final AgentResult staleRes = await agent.evaluate(
      AgentContext(
        requestId: 'w2',
        activeRoleIds: const <String>['farmer'],
        isOffline: true,
        farmContext: const FarmContext(
          farmId: 'f1',
          farmName: 'Nashik Farm',
          locationName: 'Nashik',
          totalArea: 3,
          areaUnit: 'acre',
        ),
        weatherContext: WeatherContext(
          locationKey: 'Nashik',
          rainfallMm: 0,
          fetchedAtUtc: DateTime.now().toUtc().subtract(const Duration(days: 2)),
          isStale: true,
        ),
      ),
    );
    expect(staleRes.contributingFactors.join(' '), contains('STALE'));
  });

  test('MarketTradeAgent matches buyers transparently and flags missing repos', () async {
    final MarketTradeAgent agent = MarketTradeAgent();
    final List<BuyerMatchCandidate> matched = agent.matchBuyers(
      candidates: const <BuyerMatchCandidate>[
        BuyerMatchCandidate(
          buyerName: 'Pune Agro Mart',
          commodityName: 'Soybean',
          requiredQuantityKg: 500,
          locationName: 'Pune',
        ),
        BuyerMatchCandidate(
          buyerName: 'Nashik FPO',
          commodityName: 'Soybean',
          requiredQuantityKg: 400,
          locationName: 'Nashik',
        ),
      ],
      commodityName: 'Soybean',
      availableKg: 450,
      farmerLocation: 'Nashik',
    );
    expect(matched.first.buyerName, 'Nashik FPO');

    final AgentResult unavailable = await agent.evaluate(
      const AgentContext(
        requestId: 'm1',
        activeRoleIds: <String>['farmer'],
        isOffline: true,
      ),
    );
    expect(unavailable.summary, contains('await Gauri'));
  });

  test('FinanceRiskAgent computes integer-paise profit & zero/non-zero EMI', () async {
    expect(
      FarmFinanceCalculator.calculateMonthlyEmiPaise(
        principalPaise: 1200000, // ₹12,000
        annualInterestPct: 0,
        tenureMonths: 12,
      ),
      100000, // ₹1,000
    );
    expect(
      FarmFinanceCalculator.calculateMonthlyEmiPaise(
        principalPaise: 10000000, // ₹1,00,000
        annualInterestPct: 12,
        tenureMonths: 12,
      ),
      greaterThan(880000),
    );

    final FinanceRiskAgent agent = FinanceRiskAgent();
    final AgentResult res = await agent.evaluate(
      const AgentContext(
        requestId: 'fin1',
        activeRoleIds: <String>['farmer'],
        isOffline: true,
        financialContext: FinancialContext(
          farmId: 'f1',
          totalExpensesPaise: 150000,
          totalIncomePaise: 400000,
        ),
        metadata: <String, Object?>{
          'primaryIntent': 'loan_affordability',
          'loanPrincipalPaise': 1200000,
          'annualInterestPct': 0.0,
          'tenureMonths': 12,
        },
      ),
    );
    expect(res.summary, contains('Net ₹2500.00'));
    expect(res.summary, contains('Estimated Monthly EMI: ₹1000.00'));
    expect(res.disclaimer, contains('Informational'));
  });

  test('ResourceSustainabilityAgent blocks unsafe waste & calculates gross revenue', () async {
    final ResourceSustainabilityAgent agent = ResourceSustainabilityAgent();
    final AgentResult unsafe = await agent.evaluate(
      const AgentContext(
        requestId: 'rs1',
        activeRoleIds: <String>['farmer'],
        isOffline: true,
        metadata: <String, Object?>{
          'primaryIntent': 'waste_utilization',
          'isContaminatedOrDiseased': true,
        },
      ),
    );
    expect(unsafe.summary, contains('SAFETY BLOCK'));

    final AgentResult safe = await agent.evaluate(
      const AgentContext(
        requestId: 'rs2',
        activeRoleIds: <String>['farmer'],
        isOffline: true,
        resourceContext: ResourceContext(
          farmId: 'f1',
          estimatedWasteKg: 200,
        ),
        metadata: <String, Object?>{
          'primaryIntent': 'waste_utilization',
          'isContaminatedOrDiseased': false,
          'unitPriceInrPerKg': 5.0,
        },
      ),
    );
    expect(safe.summary, contains('Composting'));
    expect(safe.summary, contains('₹1000.00'));
  });

  test('End-to-end Multi-Agent Workflows A, B, C, duplicate prevention, approval & isolation', () async {
    final UserModel darshan = await seedUser('darshan@krishiveda.test');
    final UserModel intruder = await seedUser('intruder@krishiveda.test');

    final Farm farm = await farmRepo.createFarm(
      Farm(
        ownerId: darshan.id,
        name: 'Krishi Valley',
        locationName: 'Nashik',
        totalArea: 5,
        soilType: 'Black soil',
      ),
    );
    final FarmPlot plot = await plotRepo.createPlot(
      FarmPlot(ownerId: darshan.id, farmId: farm.id, name: 'P1', area: 2),
    );
    await soilWaterRepo.saveSoilProfile(
      SoilProfile(
        ownerId: darshan.id,
        farmId: farm.id,
        soilType: 'Black soil',
        ph: 6.7,
      ),
    );
    await soilWaterRepo.saveIrrigationProfile(
      IrrigationProfile(ownerId: darshan.id, farmId: farm.id, method: 'drip'),
    );
    final CropRecord crop = await cropRepo.createCropRecord(
      CropRecord(
        ownerId: darshan.id,
        farmId: farm.id,
        plotId: plot.id,
        cropName: 'Soybean',
        sowingDate: DateTime(2026, 6, 15),
        expectedHarvestDate: DateTime.now().add(const Duration(days: 7)),
        previousCropName: 'Wheat',
      ),
    );
    await cropRepo.addHarvestRecord(
      HarvestRecord(
        ownerId: darshan.id,
        cropRecordId: crop.id,
        harvestedAt: DateTime.now(),
        quantityKg: 500,
        marketableQuantity: 420,
        recoverableWasteKg: 60,
        unusableWasteKg: 20,
      ),
    );
    await financeRepo.createIncome(
      IncomeRecord(
        ownerId: darshan.id,
        farmId: farm.id,
        sourceType: 'produce_sale',
        description: 'Soybean Sale',
        amountPaise: 500000,
        receivedAt: DateTime.now(),
      ),
    );
    await financeRepo.createExpense(
      ExpenseRecord(
        ownerId: darshan.id,
        farmId: farm.id,
        category: 'seeds',
        description: 'Soybean Seeds',
        amountPaise: 150000,
        incurredAt: DateTime.now(),
      ),
    );

    // Seed valid weather cache with rainfall >= 10mm for Workflow A
    final db = await dbService.database;
    final WeatherCache wc = WeatherCache(
      id: uuid.v4(),
      farmId: farm.id,
      locationKey: 'Nashik',
      temperatureC: 24,
      humidityPct: 84,
      rainfallMm: 18.0,
      forecastJson: '{}',
      fetchedAt: DateTime.now().toUtc(),
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 6)),
      ownerId: darshan.id,
    );
    await db.insert(DbTables.weatherCache, <String, Object?>{
      'id': wc.id,
      'farm_id': wc.farmId,
      'location_key': wc.locationKey,
      'temperature_c': wc.temperatureC,
      'humidity_pct': wc.humidityPct,
      'rainfall_mm': wc.rainfallMm,
      'forecast_json': wc.forecastJson,
      'fetched_at': wc.fetchedAt.toIso8601String(),
      'expires_at': wc.expiresAt.toIso8601String(),
      'is_demo_data': 0,
      'owner_id': wc.ownerId,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });

    // Workflow A: Weather & Crop Protection
    final OrchestrationResponse wfA = await orchestrator.handleUserRequest(
      userId: darshan.id,
      activeRoleId: 'farmer',
      requestText: 'Should I irrigate my crops today?',
      isOffline: true,
      farmId: farm.id,
    );
    expect(wfA.agentResults.length, 3);
    expect(wfA.agentResults.first.summary, contains('Postpone irrigation'));

    // Workflow B: Harvest to Waste-to-Wealth (runs Crop + Resource + Finance offline, Market reports online needed)
    final OrchestrationResponse wfB = await orchestrator.handleUserRequest(
      userId: darshan.id,
      activeRoleId: 'farmer',
      requestText: 'How can I utilize my agricultural waste?',
      isOffline: true,
      farmId: farm.id,
    );
    expect(
      wfB.agentResults.any((r) => r.domain == AgentDomain.resourceAndSustainability && r.summary.contains('60.0 kg')),
      true,
    );
    expect(
      wfB.agentResults.any((r) => r.domain == AgentDomain.financeAndRisk),
      true,
    );

    // Workflow C: Personalized Daily Farming Plan -> Approve -> Real SQLite Task
    final OrchestrationResponse wfC = await orchestrator.handleUserRequest(
      userId: darshan.id,
      activeRoleId: 'farmer',
      requestText: 'Prepare today\'s farming tasks',
      isOffline: true,
      farmId: farm.id,
    );
    expect(wfC.pendingAction, isNotNull);

    // Ownership isolation check
    await expectLater(
      () => approvalManager.approveAction(
        actionId: wfC.pendingAction!.id,
        ownerId: intruder.id,
      ),
      throwsA(isA<StateError>()),
    );

    final ApprovalOutcome approved = await approvalManager.approveAction(
      actionId: wfC.pendingAction!.id,
      ownerId: darshan.id,
    );
    expect(approved.status, 'executed');

    final List<FarmingTask> tasks = await taskRepo.listByOwner(darshan.id);
    expect(tasks.length, 1);
    expect(tasks.first.isAgentSuggested, true);

    // Duplicate task prevention on FarmOperationsAgent
    final FarmOperationsAgent opsAgent = FarmOperationsAgent();
    final DigitalFarmContextBundle bundle =
        await orchestrator.farmContextService.buildContext(
      userId: darshan.id,
      activeRoleId: 'farmer',
      isOffline: true,
      farmId: farm.id,
    );
    final AgentResult dupCheck = await opsAgent.evaluate(
      AgentContext(
        requestId: 'dup1',
        activeRoleIds: const <String>['farmer'],
        isOffline: true,
        farmContext: bundle.agentContext.farmContext,
        cropContext: bundle.agentContext.cropContext,
        metadata: <String, Object?>{'contextBundle': bundle},
      ),
    );
    expect(dupCheck.summary, contains('already scheduled'));
    expect(dupCheck.requiresUserApproval, false);

    // Agent activity history persisted
    expect((await historyService.getActivities(darshan.id)).length, greaterThanOrEqualTo(4));
  });
}
