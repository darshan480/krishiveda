import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/base/agent_interface.dart';
import 'package:krishiveda/agents/orchestrator/agent_registry.dart';
import 'package:krishiveda/agents/orchestrator/agricultural_event.dart';
import 'package:krishiveda/agents/orchestrator/approval_manager.dart';
import 'package:krishiveda/agents/orchestrator/conflict_resolver.dart';
import 'package:krishiveda/agents/orchestrator/execution_history_service.dart';
import 'package:krishiveda/agents/orchestrator/execution_plan.dart';
import 'package:krishiveda/agents/orchestrator/intent_router.dart';
import 'package:krishiveda/agents/orchestrator/master_ai_orchestrator.dart';
import 'package:krishiveda/agents/orchestrator/tool_registry.dart';
import 'package:krishiveda/agents/services/farm_context_service.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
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

/// Clearly labeled simulated test agent for Weather -> Crop -> Operations
/// multi-agent coordination tests. Not production intelligence.
class _SimulatedWeatherRainfallAgent implements KrishivedaAgent {
  @override
  AgentDomain get domain => AgentDomain.weatherAndWater;
  @override
  bool get supportsOfflineExecution => true;

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    return const AgentResult(
      domain: AgentDomain.weatherAndWater,
      summary:
          '[SIMULATED TEST] Heavy rainfall risk detected; postpone irrigation for 48 hours.',
      requiresUserApproval: false,
      isOfflineGenerated: true,
    );
  }
}

class _SimulatedDiseaseRiskAgent implements KrishivedaAgent {
  @override
  AgentDomain get domain => AgentDomain.cropIntelligence;
  @override
  bool get supportsOfflineExecution => true;

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    final Map<String, String> upstream =
        (context.metadata['upstreamResults'] as Map<String, String>?) ??
            <String, String>{};
    final String weatherNote = upstream['weather_water'] ?? 'no weather';
    return AgentResult(
      domain: AgentDomain.cropIntelligence,
      summary:
          '[SIMULATED TEST] Evaluated fungal risk using upstream weather ($weatherNote) for ${context.cropContext?.cropName ?? 'crop'}.',
      requiresUserApproval: false,
      isOfflineGenerated: true,
    );
  }
}

class _FailingTestAgent implements KrishivedaAgent {
  @override
  AgentDomain get domain => AgentDomain.resourceAndSustainability;
  @override
  bool get supportsOfflineExecution => true;

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    throw StateError('Simulated agent failure for error recovery test');
  }
}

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
  late SqliteAgentActivityRepository activityRepo;
  late SqliteAgentAuditRepository auditRepo;
  late ToolExecutor toolExecutor;
  late ApprovalManager approvalManager;
  late ExecutionHistoryService historyService;
  late MasterAiOrchestrator orchestrator;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('krishiveda_p6_');
    dbPath = p.join(tempDir.path, 'phase6.db');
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
    activityRepo = SqliteAgentActivityRepository(dbService);
    auditRepo = SqliteAgentAuditRepository(dbService);

    toolExecutor = ToolExecutor(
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
      agentRegistry: AgentRegistry(),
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
      UserModel(id: id, ownerId: id, fullName: 'Farmer', email: email),
    );
  }

  test('AgentRegistry, IntentRouter, ToolRegistry & unavailable handling', () async {
    final AgentRegistry registry = AgentRegistry();
    expect(registry.listAll().length, 6);
    expect(registry.findByCapability('daily_farming_tasks').length, 1);
    expect(registry.getByDomain(AgentDomain.cropIntelligence)!.isAvailable, false);

    const DeterministicIntentRouter router = DeterministicIntentRouter();
    final IntentMatchResult multi = await router.classify(
      'Create an inspection task for my crop leaf spots and check irrigation',
    );
    expect(multi.isDeterministic, true);
    expect(multi.allIntents, contains(AgriculturalIntent.dailyFarmingTasks));
    expect(multi.allIntents, contains(AgriculturalIntent.cropDiseaseAssistance));
    expect(multi.allIntents, contains(AgriculturalIntent.irrigationPlanning));

    final IntentMatchResult unknown = await router.classify('hello 12345');
    expect(unknown.isUnknown, true);

    final ToolResult missingTool = await toolExecutor.execute(
      toolName: 'nonexistent_tool',
      ownerId: 'u1',
    );
    expect(missingTool.isAvailable, false);
    expect(missingTool.success, false);
  });

  test('End-to-end offline crop inspection workflow, approval, SQLite persistence & isolation', () async {
    final UserModel farmer = await seedUser('farmer@krishiveda.test');
    final UserModel otherUser = await seedUser('other@krishiveda.test');

    // Missing farm data -> insufficient data without fabricating task
    final OrchestrationResponse missingFarmResp =
        await orchestrator.handleUserRequest(
      userId: farmer.id,
      activeRoleId: 'farmer',
      requestText: 'Create an inspection task for my active crop',
      isOffline: true,
    );
    expect(missingFarmResp.pendingAction, isNull);
    expect(missingFarmResp.missingDataFields, contains('farm'));
    expect(missingFarmResp.plan.status, ExecutionStatus.partiallyCompleted);

    // Seed real farm, plot, and active crop
    final Farm farm = await farmRepo.createFarm(
      Farm(
        ownerId: farmer.id,
        name: 'Sahyadri Farm',
        locationName: 'Nashik',
        totalArea: 3,
      ),
    );
    final FarmPlot plot = await plotRepo.createPlot(
      FarmPlot(
        ownerId: farmer.id,
        farmId: farm.id,
        name: 'Plot North',
        area: 1.5,
      ),
    );
    await cropRepo.createCropRecord(
      CropRecord(
        ownerId: farmer.id,
        farmId: farm.id,
        plotId: plot.id,
        cropName: 'Tomato',
        sowingDate: DateTime(2026, 7, 1),
        growthStage: 'flowering',
      ),
    );

    // Submit real request offline
    final OrchestrationResponse resp = await orchestrator.handleUserRequest(
      userId: farmer.id,
      activeRoleId: 'farmer',
      requestText: 'Create an inspection task for my active crop',
      isOffline: true,
      farmId: farm.id,
    );
    expect(resp.plan.status, ExecutionStatus.awaitingApproval);
    expect(resp.pendingAction, isNotNull);
    expect(resp.isOfflineGenerated, true);

    // Consequential tool cannot run without approval
    final ToolResult blocked = await toolExecutor.execute(
      toolName: 'create_farming_task',
      ownerId: farmer.id,
      args: <String, Object?>{'farmId': farm.id, 'title': 'Blocked'},
      userApproved: false,
    );
    expect(blocked.success, false);

    // Ownership isolation: otherUser cannot approve farmer's action
    await expectLater(
      () => approvalManager.approveAction(
        actionId: resp.pendingAction!.id,
        ownerId: otherUser.id,
      ),
      throwsA(isA<StateError>()),
    );

    // Farmer approves -> real FarmingTask created in SQLite
    final ApprovalOutcome outcome = await approvalManager.approveAction(
      actionId: resp.pendingAction!.id,
      ownerId: farmer.id,
    );
    expect(outcome.status, 'executed');
    expect(outcome.toolResult?.success, true);

    final List<FarmingTask> tasks = await taskRepo.listByOwner(farmer.id);
    expect(tasks.length, 1);
    expect(tasks.first.title, contains('Tomato'));
    expect(tasks.first.isAgentSuggested, true);

    // Reopen DB and verify execution history persisted
    await dbService.close();
    dbService = SqliteDatabaseService.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: dbPath,
    );
    await dbService.initialize();
    final ExecutionHistoryService reopenedHistory = ExecutionHistoryService(
      activityRepository: SqliteAgentActivityRepository(dbService),
      auditRepository: SqliteAgentAuditRepository(dbService),
    );
    expect((await reopenedHistory.getActivities(farmer.id)).length, greaterThanOrEqualTo(2));
    expect((await reopenedHistory.getActions(farmer.id)).first.actionStatus, 'executed');
    expect(await reopenedHistory.getLogs(farmer.id), isNotEmpty);
  });

  test('Simulated multi-agent rainfall coordination, conflict resolution, dedup, rejection & error recovery', () async {
    final UserModel farmer = await seedUser('rain@krishiveda.test');
    final Farm farm = await farmRepo.createFarm(
      Farm(ownerId: farmer.id, name: 'Rain Farm', locationName: 'Pune', totalArea: 2),
    );
    final FarmPlot plot = await plotRepo.createPlot(
      FarmPlot(ownerId: farmer.id, farmId: farm.id, name: 'P1', area: 1),
    );
    await cropRepo.createCropRecord(
      CropRecord(
        ownerId: farmer.id,
        farmId: farm.id,
        plotId: plot.id,
        cropName: 'Onion',
        sowingDate: DateTime(2026, 7, 10),
      ),
    );
    await taskRepo.createTask(
      FarmingTask(
        ownerId: farmer.id,
        farmId: farm.id,
        title: 'Run drip irrigation',
        category: 'irrigation',
        dueAt: DateTime.now().add(const Duration(hours: 4)),
      ),
    );

    final AgentRegistry registry = AgentRegistry();
    registry.register(
      AgentDescriptor(
        id: 'weather_water',
        domain: AgentDomain.weatherAndWater,
        name: 'Weather & Water Agent (Simulated)',
        supportedCapabilities: const <String>['weather_risk', 'irrigation_planning'],
        requiredContext: const <String>['farmContext'],
        requiredTools: const <String>['read_cached_weather'],
        supportsOffline: true,
        isImplemented: true,
        implementation: _SimulatedWeatherRainfallAgent(),
      ),
    );
    registry.register(
      AgentDescriptor(
        id: 'crop_intelligence',
        domain: AgentDomain.cropIntelligence,
        name: 'Crop Intelligence Agent (Simulated)',
        supportedCapabilities: const <String>['crop_disease_assistance'],
        requiredContext: const <String>['cropContext'],
        requiredTools: const <String>['read_crop_records'],
        supportsOffline: true,
        isImplemented: true,
        implementation: _SimulatedDiseaseRiskAgent(),
      ),
    );
    registry.register(
      AgentDescriptor(
        id: 'resource_sustainability',
        domain: AgentDomain.resourceAndSustainability,
        name: 'Resource Agent (Failing Test)',
        supportedCapabilities: const <String>['waste_utilization'],
        requiredContext: const <String>['farmContext'],
        requiredTools: const <String>[],
        supportsOffline: true,
        isImplemented: true,
        implementation: _FailingTestAgent(),
      ),
    );

    final MasterAiOrchestrator coordOrchestrator = MasterAiOrchestrator(
      farmContextService: FarmContextService(
        userRepository: userRepo,
        farmRepository: farmRepo,
        plotRepository: plotRepo,
        soilAndWaterRepository: soilWaterRepo,
        cropRepository: cropRepo,
        taskRepository: taskRepo,
        financeRepository: financeRepo,
      ),
      agentRegistry: registry,
      toolExecutor: toolExecutor,
      approvalManager: approvalManager,
      historyService: historyService,
    );

    final AgriculturalEvent event = AgriculturalEvent(
      type: AgriculturalEventType.rainfallRisk,
      ownerId: farmer.id,
      farmId: farm.id,
      dedupKey: 'rain_event_1',
    );

    final OrchestrationResponse first = await coordOrchestrator.handleEvent(
      event: event,
      activeRoleId: 'farmer',
      isOffline: true,
    );
    expect(first.wasDuplicateEvent, false);
    expect(first.agentResults.length, 2);
    // Upstream weather result reached Crop Intelligence agent
    expect(
      first.agentResults[1].summary,
      contains('Heavy rainfall risk detected'),
    );
    // Conflict resolver flagged weather vs irrigation task & missing soil
    final List<String> codes =
        first.conflictNotes.map((ConflictResolutionNote c) => c.conflictCode).toList();
    expect(codes, contains('weather_vs_irrigation_task'));
    expect(codes, contains('crop_vs_missing_soil'));

    // Reject proposed task
    final ApprovalOutcome rejected = await approvalManager.rejectAction(
      actionId: first.pendingAction!.id,
      ownerId: farmer.id,
    );
    expect(rejected.status, 'rejected');

    // Duplicate event prevented
    final OrchestrationResponse dup = await coordOrchestrator.handleEvent(
      event: event,
      activeRoleId: 'farmer',
      isOffline: true,
    );
    expect(dup.wasDuplicateEvent, true);

    // Error recovery: failing agent step does not crash orchestrator
    final OrchestrationResponse errorRecResp =
        await coordOrchestrator.handleUserRequest(
      userId: farmer.id,
      activeRoleId: 'farmer',
      requestText: 'How can I compost crop waste?',
      isOffline: true,
      farmId: farm.id,
    );
    expect(
      errorRecResp.plan.steps.any((ExecutionStep s) => s.status == ExecutionStatus.failed),
      true,
    );
  });
}
