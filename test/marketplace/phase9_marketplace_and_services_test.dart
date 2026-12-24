import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/base/agent_interface.dart';
import 'package:krishiveda/agents/orchestrator/approval_manager.dart';
import 'package:krishiveda/agents/orchestrator/execution_history_service.dart';
import 'package:krishiveda/agents/orchestrator/execution_plan.dart';
import 'package:krishiveda/agents/orchestrator/master_ai_orchestrator.dart';
import 'package:krishiveda/agents/orchestrator/tool_registry.dart';
import 'package:krishiveda/agents/services/farm_context_service.dart';
import 'package:krishiveda/agents/specialized/finance_risk_agent.dart';
import 'package:krishiveda/agents/specialized/specialized_agent_registry_factory.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/errors/database_exceptions.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/finance_model.dart' hide LoanRecord;
import 'package:krishiveda/data/models/marketplace_models.dart';
import 'package:krishiveda/data/models/service_models.dart';
import 'package:krishiveda/data/models/supporting_models.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_activity_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_audit_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_crop_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_finance_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_marketplace_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_notification_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_services_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_soil_water_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_sync_repository.dart';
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
  late String dbPath;
  late SqliteDatabaseService dbService;
  late SqliteUserRepository userRepo;
  late SqliteFarmRepository farmRepo;
  late SqlitePlotRepository plotRepo;
  late SqliteCropRepository cropRepo;
  late SqliteFinanceRepository financeRepo;
  late SqliteMarketplaceRepository marketRepo;
  late SqliteServicesRepository servicesRepo;
  late SqliteSyncRepository syncRepo;
  late ApprovalManager approvalManager;
  late MasterAiOrchestrator orchestrator;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('krishiveda_p9_');
    dbPath = p.join(tempDir.path, 'phase9.db');
    dbService = SqliteDatabaseService.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: dbPath,
    );
    await dbService.initialize();

    userRepo = SqliteUserRepository(dbService);
    farmRepo = SqliteFarmRepository(dbService);
    plotRepo = SqlitePlotRepository(dbService);
    cropRepo = SqliteCropRepository(dbService);
    financeRepo = SqliteFinanceRepository(dbService);
    marketRepo = SqliteMarketplaceRepository(dbService);
    servicesRepo = SqliteServicesRepository(dbService);
    syncRepo = SqliteSyncRepository(dbService);

    final SqliteAgentActivityRepository actRepo =
        SqliteAgentActivityRepository(dbService);
    final SqliteAgentAuditRepository auditRepo =
        SqliteAgentAuditRepository(dbService);

    final ToolExecutor toolExecutor = ToolExecutor(
      createDefaultToolRegistry(
        farmRepository: farmRepo,
        plotRepository: plotRepo,
        cropRepository: cropRepo,
        taskRepository: SqliteTaskRepository(dbService),
        financeRepository: financeRepo,
        agentActivityRepository: actRepo,
        agentAuditRepository: auditRepo,
        notificationRepository: SqliteNotificationRepository(dbService),
        weatherCacheRepository: SqliteWeatherCacheRepository(dbService),
        marketplaceRepository: marketRepo,
      ),
    );
    approvalManager = ApprovalManager(
      auditRepository: auditRepo,
      activityRepository: actRepo,
      toolExecutor: toolExecutor,
    );
    orchestrator = MasterAiOrchestrator(
      farmContextService: FarmContextService(
        userRepository: userRepo,
        farmRepository: farmRepo,
        plotRepository: plotRepo,
        soilAndWaterRepository: SqliteSoilAndWaterRepository(dbService),
        cropRepository: cropRepo,
        taskRepository: SqliteTaskRepository(dbService),
        financeRepository: financeRepo,
      ),
      agentRegistry: createPopulatedAgentRegistry(
        marketplaceRepository: marketRepo,
      ),
      toolExecutor: toolExecutor,
      approvalManager: approvalManager,
      historyService: ExecutionHistoryService(
        activityRepository: actRepo,
        auditRepository: auditRepo,
      ),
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

  test('Waste, Produce, Equipment, Cold Storage, Requests, Isolation & Persistence', () async {
    final UserModel u1 = await seedUser('u1@krishiveda.test');
    final UserModel u2 = await seedUser('u2@krishiveda.test');

    // Waste CRUD + search + filter
    final WasteListing w = await marketRepo.createWasteListing(
      WasteListing(
        ownerId: u1.id,
        title: 'Sugarcane Bagasse',
        wasteType: 'sugarcane_residues',
        reusePathway: 'biomass',
        quantityKg: 250,
        contaminationStatus: 'clean',
        pricePaise: 50000,
        locationName: 'Nashik',
        status: 'pending_sync',
      ),
    );
    expect(
      (await marketRepo.listWasteListingsByOwner(u1.id, query: 'bagasse')).length,
      1,
    );
    await marketRepo.updateWasteListing(w.copyWith(status: 'completed'));

    // Produce + BuyerRequirement
    final ProduceListing p = await marketRepo.createProduceListing(
      ProduceListing(
        ownerId: u1.id,
        cropName: 'Soybean',
        quantityKg: 400,
        pricePerKgPaise: 4800,
        locationName: 'Nashik',
      ),
    );
    await marketRepo.createBuyerRequirement(
      BuyerRequirement(
        ownerId: u1.id,
        commodityName: 'Soybean',
        quantityKg: 300,
        locationName: 'Nashik',
      ),
    );

    // Equipment & Cold Storage
    await marketRepo.createEquipmentListing(
      EquipmentListing(
        ownerId: u1.id,
        equipmentName: 'John Deere Tractor',
        category: 'tractor',
        hourlyRatePaise: 60000,
        locationName: 'Nashik',
      ),
    );
    await marketRepo.createColdStorageListing(
      ColdStorageListing(
        ownerId: u1.id,
        facilityName: 'Sahyadri Cold Hub',
        availableCapacityTons: 120,
        ratePerQuintalDayPaise: 1500,
        locationName: 'Nashik',
      ),
    );
    expect(
      (await marketRepo.listColdStorageListings(ownerId: u1.id, locationQuery: 'nashik')).length,
      1,
    );

    // MarketplaceRequest valid & invalid transitions + ownership isolation
    final MarketplaceRequest req = await marketRepo.createMarketplaceRequest(
      MarketplaceRequest(
        ownerId: u1.id,
        listingType: 'produce',
        listingId: p.id,
        requesterId: u2.id,
        quantityKg: 100,
      ),
    );
    await expectLater(
      () => marketRepo.transitionRequestStatus(
        requestId: req.id,
        ownerId: u2.id,
        nextStatus: 'accepted',
      ),
      throwsA(isA<AppDatabaseException>()),
    );
    final MarketplaceRequest accepted = await marketRepo.transitionRequestStatus(
      requestId: req.id,
      ownerId: u1.id,
      nextStatus: 'accepted',
    );
    expect(accepted.status, 'accepted');
    final MarketplaceRequest done = await marketRepo.transitionRequestStatus(
      requestId: req.id,
      ownerId: u1.id,
      nextStatus: 'completed',
    );
    expect(done.status, 'completed');
    await expectLater(
      () => marketRepo.transitionRequestStatus(
        requestId: req.id,
        ownerId: u1.id,
        nextStatus: 'pending',
      ),
      throwsA(isA<ValidationException>()),
    );

    // Ownership isolation
    expect(await marketRepo.listWasteListingsByOwner(u2.id), isEmpty);
    expect(await syncRepo.countPending(ownerId: u1.id), greaterThan(0));

    // Reopen DB to verify offline persistence
    await dbService.close();
    dbService = SqliteDatabaseService.forTesting(
      databaseFactory: databaseFactoryFfi,
      databasePath: dbPath,
    );
    await dbService.initialize();
    final SqliteMarketplaceRepository reopened =
        SqliteMarketplaceRepository(dbService);
    expect((await reopened.listWasteListingsByOwner(u1.id)).first.status, 'completed');
  });

  test('Loans, EMI, Schemes, Sustainability & End-to-End Waste-to-Wealth Workflow', () async {
    final UserModel farmer = await seedUser('w2w@krishiveda.test');
    final Farm farm = await farmRepo.createFarm(
      Farm(ownerId: farmer.id, name: 'Green Farm', locationName: 'Pune', totalArea: 4),
    );
    final FarmPlot plot = await plotRepo.createPlot(
      FarmPlot(ownerId: farmer.id, farmId: farm.id, name: 'P1', area: 2),
    );
    final CropRecord crop = await cropRepo.createCropRecord(
      CropRecord(
        ownerId: farmer.id,
        farmId: farm.id,
        plotId: plot.id,
        cropName: 'Tomato',
        sowingDate: DateTime(2026, 7, 1),
      ),
    );
    await cropRepo.addHarvestRecord(
      HarvestRecord(
        ownerId: farmer.id,
        cropRecordId: crop.id,
        harvestedAt: DateTime.now(),
        quantityKg: 300,
        marketableQuantity: 220,
        recoverableWasteKg: 75,
        unusableWasteKg: 5,
      ),
    );
    await financeRepo.createIncome(
      IncomeRecord(
        ownerId: farmer.id,
        farmId: farm.id,
        sourceType: 'waste_sales',
        description: 'Compost Sale',
        amountPaise: 25000,
        receivedAt: DateTime.now(),
      ),
    );

    // Loan & Payment
    final LoanRecord loan = await servicesRepo.createLoan(
      LoanRecord(
        ownerId: farmer.id,
        farmId: farm.id,
        lenderName: 'Rural Bank',
        purpose: 'Drip Setup',
        principalPaise: 1000000,
        interestRatePct: 7.0,
        tenureMonths: 12,
        startDate: DateTime.now(),
      ),
    );
    final LoanRecord afterPay = await servicesRepo.recordLoanPayment(
      loanId: loan.id,
      ownerId: farmer.id,
      paymentPaise: 200000,
    );
    expect(afterPay.outstandingPaise, 800000);
    expect(
      FarmFinanceCalculator.calculateMonthlyEmiPaise(
        principalPaise: 1000000,
        annualInterestPct: 0,
        tenureMonths: 10,
      ),
      100000,
    );

    // Verified official schemes
    final List<GovernmentScheme> schemes = await servicesRepo.listSchemes();
    expect(schemes.map((GovernmentScheme s) => s.schemeCode), contains('PM-KISAN'));

    // Sustainability metrics
    final SustainabilityMetricsSnapshot snap =
        await servicesRepo.computeSustainabilityMetrics(farmer.id);
    expect(snap.recoverableWasteKg, 75.0);
    expect(snap.recordedWasteIncomePaise, 25000);

    // End-to-end Multi-Agent Waste-to-Wealth Workflow
    final OrchestrationResponse resp = await orchestrator.handleUserRequest(
      userId: farmer.id,
      activeRoleId: 'farmer',
      requestText: 'How can I utilize my agricultural waste?',
      isOffline: true,
      farmId: farm.id,
    );
    expect(resp.plan.status, ExecutionStatus.awaitingApproval);
    expect(resp.pendingAction, isNotNull);
    expect(resp.pendingAction!.actionType, 'create_waste_listing_draft');
    expect(
      resp.agentResults.any((AgentResult r) => r.domain == AgentDomain.resourceAndSustainability),
      true,
    );

    final ApprovalOutcome approved = await approvalManager.approveAction(
      actionId: resp.pendingAction!.id,
      ownerId: farmer.id,
    );
    expect(approved.status, 'executed');

    final List<WasteListing> listings =
        await marketRepo.listWasteListingsByOwner(farmer.id);
    expect(listings.length, 1);
    expect(listings.first.quantityKg, 75.0);
    expect(listings.first.status, 'pending_sync');
  });
}
