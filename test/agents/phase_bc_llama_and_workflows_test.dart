import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/llm/llama_gateway_service.dart';
import 'package:krishiveda/agents/orchestrator/approval_manager.dart';
import 'package:krishiveda/agents/orchestrator/conversation_memory.dart';
import 'package:krishiveda/agents/orchestrator/execution_history_service.dart';
import 'package:krishiveda/agents/orchestrator/master_ai_orchestrator.dart';
import 'package:krishiveda/agents/orchestrator/tool_registry.dart';
import 'package:krishiveda/agents/services/farm_context_service.dart';
import 'package:krishiveda/agents/specialized/specialized_agent_registry_factory.dart';
import 'package:krishiveda/app/navigation/ai_navigation_service.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/utils/uuid_generator.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/finance_model.dart';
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

import '../database/test_db_helper.dart';

class _FakeLlamaGateway extends LlamaGatewayService {
  _FakeLlamaGateway({this.failUnavailable = false})
      : super(baseUrl: 'http://127.0.0.1:8000', apiToken: 'test');

  final bool failUnavailable;
  final List<List<Map<String, String>>> capturedHistories =
      <List<Map<String, String>>>[];

  @override
  Future<GoalPlanResult> planGoal({
    required String ownerId,
    required String goalText,
    required String localeCode,
    required String localDateIso,
    Map<String, Object?> farmContextSummary = const <String, Object?>{},
    List<String> farmerMemory = const <String>[],
    List<Map<String, String>> history = const <Map<String, String>>[],
  }) async {
    if (failUnavailable) {
      throw const LlamaUnavailableException('Server offline');
    }
    capturedHistories.add(history);
    final String lower = goalText.toLowerCase();
    if (lower.contains('vermicompost')) {
      return const GoalPlanResult(
        objectiveSummary: 'General vermicompost question',
        language: 'en',
        isGeneralQuestion: true,
        directAnswer:
            'Layer moist crop residue with cow dung and earthworms in a shaded pit.',
        model: 'llama3.2:3b',
        latencyMs: 40,
      );
    }
    if (lower.contains('crops am i') || lower.contains('first one')) {
      return const GoalPlanResult(
        objectiveSummary: 'Read active crops',
        language: 'en',
        steps: <GoalStepProposal>[
          GoalStepProposal(
            stepId: 's1',
            agentId: 'crop_intelligence',
            objective: 'Read crop records',
            toolName: 'read_crop_records',
          ),
        ],
        model: 'llama3.2:3b',
        latencyMs: 50,
      );
    }
    if (lower.contains('spent this month')) {
      return const GoalPlanResult(
        objectiveSummary: 'Check monthly expenses',
        language: 'en',
        steps: <GoalStepProposal>[
          GoalStepProposal(
            stepId: 's1',
            agentId: 'finance_risk',
            objective: 'Calculate monthly expenses',
            toolName: 'read_monthly_expenses',
          ),
        ],
        model: 'llama3.2:3b',
        latencyMs: 45,
      );
    }
    if (lower.contains('remind me')) {
      return GoalPlanResult(
        objectiveSummary: 'Create inspection task',
        language: 'en',
        steps: <GoalStepProposal>[
          GoalStepProposal(
            stepId: 's1',
            agentId: 'farm_operations',
            objective: 'Create inspection reminder',
            toolName: 'create_farming_task',
            args: <String, Object?>{
              'title': 'Inspect crops',
              'due_date_iso': '${localDateIso}T09:00:00Z',
            },
            requiresConfirmation: true,
          ),
        ],
        model: 'llama3.2:3b',
        latencyMs: 55,
      );
    }
    if (lower.contains('take me to my crops')) {
      return const GoalPlanResult(
        objectiveSummary: 'Open My Crop',
        language: 'en',
        navigation: LlamaNavigationProposal(routeId: 'my_crop'),
        directAnswer: 'Opening My Crop for you.',
        model: 'llama3.2:3b',
        latencyMs: 30,
      );
    }
    return const GoalPlanResult(
      objectiveSummary: 'Check weather forecast',
      language: 'en',
      steps: <GoalStepProposal>[
        GoalStepProposal(
          stepId: 's1',
          agentId: 'weather_water',
          objective: 'Fetch weather',
          toolName: 'get_live_weather_forecast',
        ),
      ],
      model: 'llama3.2:3b',
      latencyMs: 40,
    );
  }

  @override
  Future<String> synthesize({
    required String ownerId,
    required String userMessage,
    required String localeCode,
    required String intent,
    required List<Map<String, Object?>> toolResults,
    List<Map<String, String>> history = const <Map<String, String>>[],
  }) async {
    if (failUnavailable) {
      throw const LlamaUnavailableException('Server offline');
    }
    return toolResults
        .map((Map<String, Object?> r) => (r['message'] as String?) ?? '')
        .where((String s) => s.isNotEmpty)
        .join(' ');
  }
}

void main() {
  test(
      'MasterAiOrchestrator executes Llama-proposed tools, multi-turn memory, approval gating, navigation, and offline fallback',
      () async {
    final SqliteDatabaseService db = await openInMemoryTestDb();
    addTearDown(db.close);

    final SqliteUserRepository userRepo = SqliteUserRepository(db);
    final SqliteFarmRepository farmRepo = SqliteFarmRepository(db);
    final SqlitePlotRepository plotRepo = SqlitePlotRepository(db);
    final SqliteCropRepository cropRepo = SqliteCropRepository(db);
    final SqliteTaskRepository taskRepo = SqliteTaskRepository(db);
    final SqliteFinanceRepository financeRepo = SqliteFinanceRepository(db);
    final SqliteSoilAndWaterRepository soilRepo = SqliteSoilAndWaterRepository(db);
    final SqliteAgentActivityRepository actRepo =
        SqliteAgentActivityRepository(db);
    final SqliteAgentAuditRepository auditRepo = SqliteAgentAuditRepository(db);

    final String uid = UuidGenerator.v4();
    await userRepo.createUser(
      UserModel(id: uid, ownerId: uid, fullName: 'Darshan', email: 'd@k.org'),
    );
    final Farm farm = await farmRepo.createFarm(
      Farm(ownerId: uid, name: 'Main Farm', locationName: 'Pune', totalArea: 3.0),
    );
    final FarmPlot plot = await plotRepo.createPlot(
      FarmPlot(ownerId: uid, farmId: farm.id, name: 'Plot 1', area: 1.5),
    );
    await cropRepo.createCropRecord(
      CropRecord(
        ownerId: uid,
        farmId: farm.id,
        plotId: plot.id,
        cropName: 'Onion',
        sowingDate: DateTime.utc(2026, 11, 1),
        status: 'active',
      ),
    );
    await financeRepo.createExpense(
      ExpenseRecord(
        ownerId: uid,
        farmId: farm.id,
        category: 'seeds',
        description: 'Onion seeds',
        amountPaise: 125000,
        incurredAt: DateTime.now().toUtc(),
      ),
    );

    final ToolExecutor toolExecutor = ToolExecutor(
      createDefaultToolRegistry(
        farmRepository: farmRepo,
        plotRepository: plotRepo,
        cropRepository: cropRepo,
        taskRepository: taskRepo,
        financeRepository: financeRepo,
        agentActivityRepository: actRepo,
        agentAuditRepository: auditRepo,
        notificationRepository: SqliteNotificationRepository(db),
        weatherCacheRepository: SqliteWeatherCacheRepository(db),
      ),
    );
    final ApprovalManager approvalManager = ApprovalManager(
      auditRepository: auditRepo,
      activityRepository: actRepo,
      toolExecutor: toolExecutor,
    );
    final _FakeLlamaGateway fakeLlama = _FakeLlamaGateway();
    final ConversationSessionMemory memory = ConversationSessionMemory();

    final MasterAiOrchestrator orchestrator = MasterAiOrchestrator(
      farmContextService: FarmContextService(
        userRepository: userRepo,
        farmRepository: farmRepo,
        plotRepository: plotRepo,
        soilAndWaterRepository: soilRepo,
        cropRepository: cropRepo,
        taskRepository: taskRepo,
        financeRepository: financeRepo,
      ),
      agentRegistry: createPopulatedAgentRegistry(),
      toolExecutor: toolExecutor,
      approvalManager: approvalManager,
      historyService: ExecutionHistoryService(
        activityRepository: actRepo,
        auditRepository: auditRepo,
      ),
      llamaGateway: fakeLlama,
      memory: memory,
    );

    // Workflow 1 + Multi-turn
    final OrchestrationResponse w1 = await orchestrator.handleUserRequest(
      userId: uid,
      activeRoleId: 'farmer',
      requestText: 'What crops am I currently growing?',
      isOffline: false,
    );
    expect(w1.usedLlama, isTrue);
    expect(w1.summary, contains('1 crop'));

    final OrchestrationResponse followUp = await orchestrator.handleUserRequest(
      userId: uid,
      activeRoleId: 'farmer',
      requestText: 'When did I plant the first one?',
      isOffline: false,
    );
    expect(followUp.usedLlama, isTrue);
    expect(fakeLlama.capturedHistories.last.length, 2);

    // Workflow 2: Weather (missing coordinates handled honestly)
    final OrchestrationResponse w2 = await orchestrator.handleUserRequest(
      userId: uid,
      activeRoleId: 'farmer',
      requestText: 'Will it rain tomorrow?',
      isOffline: false,
    );
    expect(w2.summary, contains('no GPS coordinates'));

    // Workflow 3: Deterministic monthly expenses (₹1250.00)
    final OrchestrationResponse w3 = await orchestrator.handleUserRequest(
      userId: uid,
      activeRoleId: 'farmer',
      requestText: 'How much have I spent this month?',
      isOffline: false,
    );
    expect(w3.summary, contains('1250.00'));

    // Workflow 4: Farming task requires confirmation -> saves on approval
    final OrchestrationResponse w4 = await orchestrator.handleUserRequest(
      userId: uid,
      activeRoleId: 'farmer',
      requestText: 'Remind me to inspect my crops tomorrow.',
      isOffline: false,
    );
    expect(w4.pendingAction, isNotNull);
    final ApprovalOutcome approved = await approvalManager.approveAction(
      actionId: w4.pendingAction!.id,
      ownerId: uid,
    );
    expect(approved.toolResult?.success, isTrue);
    final tasks = await taskRepo.listByOwner(uid);
    expect(tasks.any((t) => t.title == 'Inspect crops'), isTrue);

    // Workflow 5: Allowlisted Navigation
    final OrchestrationResponse w5 = await orchestrator.handleUserRequest(
      userId: uid,
      activeRoleId: 'farmer',
      requestText: 'Take me to my crops.',
      isOffline: false,
    );
    expect(w5.requestedNavigationRoute, 'my_crop');
    expect(AiNavigationService.isAllowed('my_crop'), isTrue);
    expect(AiNavigationService.isAllowed('arbitrary_evil_route'), isFalse);

    // General Agricultural Q&A without forcing unnecessary app tools
    final OrchestrationResponse general = await orchestrator.handleUserRequest(
      userId: uid,
      activeRoleId: 'farmer',
      requestText: 'How do I make vermicompost?',
      isOffline: false,
    );
    expect(general.usedLlama, isTrue);
    expect(general.summary, contains('earthworms'));
    expect(memory.factsFor(uid), isNotEmpty);

    // Offline / Server-Unavailable Fallback
    final MasterAiOrchestrator offlineOrch = MasterAiOrchestrator(
      farmContextService: orchestrator.farmContextService,
      agentRegistry: orchestrator.agentRegistry,
      toolExecutor: toolExecutor,
      approvalManager: approvalManager,
      historyService: orchestrator.historyService,
      llamaGateway: _FakeLlamaGateway(failUnavailable: true),
    );
    final OrchestrationResponse fallback = await offlineOrch.handleUserRequest(
      userId: uid,
      activeRoleId: 'farmer',
      requestText: 'Check crop disease risk',
      isOffline: false,
    );
    expect(fallback.usedLlama, isFalse);
    expect(fallback.agentResults, isNotEmpty);

    // Memory isolation: other user sees empty history
    expect(memory.historyFor(UuidGenerator.v4()), isEmpty);
  });
}
