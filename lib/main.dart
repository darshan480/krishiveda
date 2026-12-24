import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'agents/llm/llama_gateway_service.dart';
import 'agents/orchestrator/approval_manager.dart';
import 'agents/orchestrator/conversation_memory.dart';
import 'agents/orchestrator/execution_history_service.dart';
import 'agents/orchestrator/master_ai_orchestrator.dart';
import 'agents/orchestrator/tool_registry.dart';
import 'agents/services/farm_context_service.dart';
import 'agents/specialized/specialized_agent_registry_factory.dart';
import 'app/krishiveda_app.dart';
import 'core/config/supabase_config.dart';
import 'core/database/sqlite_database_service.dart';
import 'core/services/open_meteo_weather_provider.dart';
import 'core/services/proactive_monitor_service.dart';
import 'core/services/profile_photo_storage.dart';
import 'core/sync/sync_engine.dart';
import 'data/repositories/sqlite_sync_repository.dart';
import 'features/community/data/community_repository.dart';
import 'data/repositories/sqlite_agent_activity_repository.dart';
import 'data/repositories/sqlite_agent_audit_repository.dart';
import 'data/repositories/sqlite_crop_repository.dart';
import 'data/repositories/sqlite_farm_repository.dart';
import 'data/repositories/sqlite_finance_repository.dart';
import 'data/repositories/sqlite_marketplace_repository.dart';
import 'data/repositories/sqlite_notification_repository.dart';
import 'data/repositories/sqlite_role_profile_repository.dart';
import 'data/repositories/sqlite_services_repository.dart';
import 'data/repositories/sqlite_soil_water_repository.dart';
import 'data/repositories/sqlite_task_repository.dart';
import 'data/repositories/sqlite_user_preferences_repository.dart';
import 'data/repositories/sqlite_user_repository.dart';
import 'data/repositories/sqlite_weather_cache_repository.dart';
import 'features/ai_companion/presentation/orchestrator_controller.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/secure_session_manager.dart';
import 'features/auth/data/supabase_auth_service.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/home/presentation/dashboard_controller.dart';
import 'features/profile/presentation/profile_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SqliteDatabaseService dbService = SqliteDatabaseService.instance;
  try {
    await dbService.initialize();
    debugPrint(
      'KRISHIVEDA SQLite initialized: ${dbService.databaseName} '
      '(v${dbService.schemaVersion})',
    );
  } catch (error, stackTrace) {
    debugPrint('KRISHIVEDA SQLite initialization failed: $error\n$stackTrace');
  }

  final SupabaseConfig supabaseConfig = SupabaseConfig.fromEnvironment();
  if (supabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: supabaseConfig.url,
        publishableKey: supabaseConfig.anonKey,
      );
      debugPrint('KRISHIVEDA Supabase initialized.');
    } catch (error) {
      debugPrint('KRISHIVEDA Supabase initialization failed: $error');
    }
  } else {
    debugPrint(supabaseConfig.missingConfigMessage);
  }

  final SqliteUserRepository userRepository = SqliteUserRepository(dbService);
  final SqliteUserPreferencesRepository preferencesRepository =
      SqliteUserPreferencesRepository(dbService);

  final AuthController authController = AuthController(
    repository: AuthRepository(
      authService: SupabaseAuthService(config: supabaseConfig),
      sessionManager: SecureStorageSessionManager(),
      userRepository: userRepository,
      preferencesRepository: preferencesRepository,
    ),
  );

  final ProfileController profileController = ProfileController(
    authController: authController,
    userRepository: userRepository,
    roleProfileRepository: SqliteRoleProfileRepository(dbService),
    preferencesRepository: preferencesRepository,
    photoStorage: const LocalProfilePhotoStorage(),
  );

  final SqliteFarmRepository farmRepository = SqliteFarmRepository(dbService);
  final SqlitePlotRepository plotRepository = SqlitePlotRepository(dbService);
  final SqliteCropRepository cropRepository = SqliteCropRepository(dbService);
  final SqliteTaskRepository taskRepository = SqliteTaskRepository(dbService);
  final SqliteAgentActivityRepository agentActivityRepository =
      SqliteAgentActivityRepository(dbService);
  final SqliteSoilAndWaterRepository soilAndWaterRepository =
      SqliteSoilAndWaterRepository(dbService);
  final SqliteFinanceRepository financeRepository =
      SqliteFinanceRepository(dbService);
  final SqliteAgentAuditRepository agentAuditRepository =
      SqliteAgentAuditRepository(dbService);
  final SqliteMarketplaceRepository marketplaceRepository =
      SqliteMarketplaceRepository(dbService);
  final SqliteServicesRepository servicesRepository =
      SqliteServicesRepository(dbService);
  final SqliteNotificationRepository notificationRepository =
      SqliteNotificationRepository(dbService);
  final SqliteWeatherCacheRepository weatherCacheRepository =
      SqliteWeatherCacheRepository(dbService);
  final SqliteSyncRepository syncRepository = SqliteSyncRepository(dbService);
  final SqliteCommunityRepository communityRepository =
      SqliteCommunityRepository(dbService);

  final OpenMeteoWeatherProvider weatherProvider = OpenMeteoWeatherProvider(
    cacheRepository: weatherCacheRepository,
  );
  final SyncEngine syncEngine = SyncEngine(
    syncRepository: syncRepository,
    remoteAdapter: SupabaseRemoteSyncAdapter(),
  );
  final ProactiveMonitorService proactiveMonitorService =
      ProactiveMonitorService(notificationRepository: notificationRepository);

  final DashboardController dashboardController = DashboardController(
    authController: authController,
    farmRepository: farmRepository,
    plotRepository: plotRepository,
    cropRepository: cropRepository,
    taskRepository: taskRepository,
    agentActivityRepository: agentActivityRepository,
    soilAndWaterRepository: soilAndWaterRepository,
  );

  final ConversationSessionMemory sessionMemory = ConversationSessionMemory();

  final ToolExecutor toolExecutor = ToolExecutor(
    createDefaultToolRegistry(
      farmRepository: farmRepository,
      plotRepository: plotRepository,
      cropRepository: cropRepository,
      taskRepository: taskRepository,
      financeRepository: financeRepository,
      agentActivityRepository: agentActivityRepository,
      agentAuditRepository: agentAuditRepository,
      notificationRepository: notificationRepository,
      weatherCacheRepository: weatherCacheRepository,
      marketplaceRepository: marketplaceRepository,
      weatherProvider: weatherProvider,
      servicesRepository: servicesRepository,
      soilAndWaterRepository: soilAndWaterRepository,
      userRepository: userRepository,
      sessionMemory: sessionMemory,
    ),
  );

  final ApprovalManager approvalManager = ApprovalManager(
    auditRepository: agentAuditRepository,
    activityRepository: agentActivityRepository,
    toolExecutor: toolExecutor,
  );

  final ExecutionHistoryService historyService = ExecutionHistoryService(
    activityRepository: agentActivityRepository,
    auditRepository: agentAuditRepository,
  );

  final MasterAiOrchestrator masterOrchestrator = MasterAiOrchestrator(
    farmContextService: FarmContextService(
      userRepository: userRepository,
      farmRepository: farmRepository,
      plotRepository: plotRepository,
      soilAndWaterRepository: soilAndWaterRepository,
      cropRepository: cropRepository,
      taskRepository: taskRepository,
      financeRepository: financeRepository,
    ),
    agentRegistry: createPopulatedAgentRegistry(
      marketplaceRepository: marketplaceRepository,
      weatherDataProvider: weatherProvider,
    ),
    toolExecutor: toolExecutor,
    approvalManager: approvalManager,
    historyService: historyService,
    llamaGateway: LlamaGatewayService(),
    memory: sessionMemory,
  );

  final OrchestratorController orchestratorController = OrchestratorController(
    orchestrator: masterOrchestrator,
    approvalManager: approvalManager,
    historyService: historyService,
    authController: authController,
    profileController: profileController,
    dashboardController: dashboardController,
  );

  runApp(
    KrishivedaApp(
      authController: authController,
      profileController: profileController,
      dashboardController: dashboardController,
      orchestratorController: orchestratorController,
      marketplaceRepository: marketplaceRepository,
      financeRepository: financeRepository,
      servicesRepository: servicesRepository,
      syncEngine: syncEngine,
      notificationRepository: notificationRepository,
      proactiveMonitorService: proactiveMonitorService,
      communityRepository: communityRepository,
      weatherProvider: weatherProvider,
    ),
  );
}
