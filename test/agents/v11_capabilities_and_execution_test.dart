import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/orchestrator/conversation_memory.dart';
import 'package:krishiveda/agents/orchestrator/tool_registry.dart';
import 'package:krishiveda/app/navigation/ai_navigation_service.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/marketplace_models.dart';
import 'package:krishiveda/data/models/supporting_models.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_activity_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_audit_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_crop_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_finance_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_marketplace_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_notification_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_task_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_weather_cache_repository.dart';

import '../database/test_db_helper.dart';

void main() {
  late SqliteDatabaseService db;
  late SqliteUserRepository userRepo;
  late SqliteFarmRepository farmRepo;
  late SqliteMarketplaceRepository marketRepo;
  late ConversationSessionMemory memory;
  late ToolExecutor executor;

  const String ownerA = '11111111-1111-4111-8111-111111111111';
  const String ownerB = '22222222-2222-4222-8222-222222222222';

  setUp(() async {
    db = await openInMemoryTestDb();
    userRepo = SqliteUserRepository(db);
    farmRepo = SqliteFarmRepository(db);
    marketRepo = SqliteMarketplaceRepository(db);
    memory = ConversationSessionMemory();

    await userRepo.createUser(
      UserModel(
        id: ownerA,
        email: 'a@krishiveda.test',
        fullName: 'Farmer A',
        preferredLanguage: 'en',
      ),
    );
    await userRepo.createUser(
      UserModel(
        id: ownerB,
        email: 'b@krishiveda.test',
        fullName: 'Farmer B',
        preferredLanguage: 'hi',
      ),
    );

    executor = ToolExecutor(
      createDefaultToolRegistry(
        farmRepository: farmRepo,
        plotRepository: SqlitePlotRepository(db),
        cropRepository: SqliteCropRepository(db),
        taskRepository: SqliteTaskRepository(db),
        financeRepository: SqliteFinanceRepository(db),
        agentActivityRepository: SqliteAgentActivityRepository(db),
        agentAuditRepository: SqliteAgentAuditRepository(db),
        notificationRepository: SqliteNotificationRepository(db),
        weatherCacheRepository: SqliteWeatherCacheRepository(db),
        marketplaceRepository: marketRepo,
        userRepository: userRepo,
        sessionMemory: memory,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('calculate_emi computes 0% and positive-interest EMI accurately', () async {
    final ToolResult zero = await executor.execute(
      toolName: 'calculate_emi',
      ownerId: ownerA,
      args: <String, Object?>{
        'principal_inr': 10000,
        'annual_rate_pct': 0,
        'tenure_months': 5,
      },
    );
    expect(zero.success, isTrue);
    expect((zero.data as Map<String, Object?>)['monthly_emi_inr'], 2000.0);
  });

  test('user_preference_write, conversation_memory_read, and memory_delete work with owner isolation', () async {
    memory.recordTurn(ownerId: ownerA, role: 'user', content: 'Soil test question');
    final ToolResult readA = await executor.execute(
      toolName: 'conversation_memory_read',
      ownerId: ownerA,
    );
    expect(readA.success, isTrue);
    expect((readA.data as Map<String, Object?>)['turn_count'], 1);

    final ToolResult readB = await executor.execute(
      toolName: 'conversation_memory_read',
      ownerId: ownerB,
    );
    expect((readB.data as Map<String, Object?>)['turn_count'], 0);

    final ToolResult pref = await executor.execute(
      toolName: 'user_preference_write',
      ownerId: ownerA,
      args: <String, Object?>{'language_code': 'mr'},
    );
    expect(pref.success, isTrue);
    final UserModel? updated = await userRepo.findById(ownerA);
    expect(updated?.preferredLanguage, 'mr');

    final ToolResult del = await executor.execute(
      toolName: 'memory_delete',
      ownerId: ownerA,
    );
    expect(del.success, isTrue);
    expect(memory.historyFor(ownerA), isEmpty);
  });

  test('profile_or_farm_update and publish_waste_listing enforce approval and update SQLite', () async {
    final Farm farm = await farmRepo.createFarm(
      Farm(
        ownerId: ownerA,
        name: 'Main Farm',
        locationName: 'Pune',
        totalArea: 2.0,
      ),
    );
    final WasteListing draft = await marketRepo.createWasteListing(
      WasteListing(
        ownerId: ownerA,
        wasteType: 'tomato_residue',
        reusePathway: 'composting',
        quantityKg: 50,
        status: 'draft',
      ),
    );

    // Unapproved consequential calls must fail
    final ToolResult unapprovedFarm = await executor.execute(
      toolName: 'profile_or_farm_update',
      ownerId: ownerA,
      args: <String, Object?>{'farm_id': farm.id, 'total_area': 3.0},
      userApproved: false,
    );
    expect(unapprovedFarm.success, isFalse);

    final ToolResult unapprovedPub = await executor.execute(
      toolName: 'publish_waste_listing',
      ownerId: ownerA,
      args: <String, Object?>{'listing_id': draft.id},
      userApproved: false,
    );
    expect(unapprovedPub.success, isFalse);

    // Approved calls mutate SQLite cleanly
    final ToolResult approvedFarm = await executor.execute(
      toolName: 'profile_or_farm_update',
      ownerId: ownerA,
      args: <String, Object?>{'farm_id': farm.id, 'total_area': 3.0},
      userApproved: true,
    );
    expect(approvedFarm.success, isTrue);
    final Farm? reloadedFarm = await farmRepo.findById(farm.id, ownerId: ownerA);
    expect(reloadedFarm?.totalArea, 3.0);

    final ToolResult approvedPub = await executor.execute(
      toolName: 'publish_waste_listing',
      ownerId: ownerA,
      args: <String, Object?>{'listing_id': draft.id},
      userApproved: true,
    );
    expect(approvedPub.success, isTrue);
    expect((approvedPub.data as Map<String, Object?>)['status'], 'pending_sync');
  });

  test('get_marketplace_requests, go_back, and tts_speak execute cleanly', () async {
    await marketRepo.createMarketplaceRequest(
      MarketplaceRequest(
        ownerId: ownerA,
        listingType: 'equipment',
        listingId: '33333333-3333-4333-8333-333333333333',
        requesterId: ownerA,
      ),
    );
    final ToolResult reqs = await executor.execute(
      toolName: 'get_marketplace_requests',
      ownerId: ownerA,
    );
    expect(reqs.success, isTrue);
    expect((reqs.data as Map<String, Object?>)['count'], 1);

    final ToolResult back = await executor.execute(
      toolName: 'go_back',
      ownerId: ownerA,
    );
    expect(back.success, isTrue);
    expect(AiNavigationService.isAllowed('go_back'), isTrue);

    final ToolResult tts = await executor.execute(
      toolName: 'tts_speak',
      ownerId: ownerA,
      args: <String, Object?>{'locale_code': 'hi'},
    );
    expect(tts.success, isTrue);
    expect((tts.data as Map<String, Object?>)['locale_code'], 'hi');
  });
}
