import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';

import '../../core/database/database_constants.dart';
import '../../core/services/government_scheme_service.dart';
import '../../core/services/mandi_price_provider.dart';
import '../../core/services/open_meteo_weather_provider.dart';
import '../../core/services/youtube_video_service.dart';
import '../../data/models/agent_model.dart';
import '../../data/models/crop_model.dart';
import '../../data/models/farm_model.dart';
import '../../data/models/finance_model.dart';
import '../../data/models/marketplace_models.dart';
import '../../data/models/service_models.dart';
import '../../data/models/supporting_models.dart';
import '../../data/models/task_model.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/repository_contracts.dart';
import '../../data/repositories/sqlite_agent_audit_repository.dart';
import '../../data/repositories/sqlite_marketplace_repository.dart';
import '../../data/repositories/sqlite_notification_repository.dart';
import '../../data/repositories/sqlite_services_repository.dart';
import '../../data/repositories/sqlite_weather_cache_repository.dart';
import 'conversation_memory.dart';

/// Consequence classification for orchestrator tools.
enum ToolRiskLevel {
  readOnly,
  lowRiskLocal,
  consequential,
}

/// Result of invoking a registered [AgentTool].
class ToolResult {
  const ToolResult({
    required this.toolName,
    required this.success,
    this.isAvailable = true,
    this.data,
    this.message,
    this.errorMessage,
  });

  final String toolName;
  final bool success;
  final bool isAvailable;
  final Object? data;
  final String? message;
  final String? errorMessage;

  factory ToolResult.unavailable(String toolName, String reason) => ToolResult(
        toolName: toolName,
        success: false,
        isAvailable: false,
        errorMessage: reason,
      );
}

/// Reusable tool contract executed by [ToolExecutor].
abstract interface class AgentTool {
  String get name;
  String get description;
  ToolRiskLevel get riskLevel;

  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  });
}

/// Registry holding only actually implemented tools.
class ToolRegistry {
  final Map<String, AgentTool> _tools = <String, AgentTool>{};

  void register(AgentTool tool) {
    _tools[tool.name] = tool;
  }

  AgentTool? find(String name) => _tools[name];

  List<AgentTool> listAll() => _tools.values.toList();
}

/// Validates ownership, enforces approval policies, and runs registered tools.
class ToolExecutor {
  const ToolExecutor(this.registry);

  final ToolRegistry registry;

  Future<ToolResult> execute({
    required String toolName,
    required String ownerId,
    Map<String, Object?> args = const <String, Object?>{},
    bool userApproved = false,
  }) async {
    if (ownerId.trim().isEmpty) {
      return ToolResult(
        toolName: toolName,
        success: false,
        errorMessage: 'Authenticated ownerId is required.',
      );
    }

    final AgentTool? tool = registry.find(toolName);
    if (tool == null) {
      return ToolResult.unavailable(
        toolName,
        'Tool "$toolName" is not registered or unavailable.',
      );
    }

    if (tool.riskLevel == ToolRiskLevel.consequential && !userApproved) {
      return ToolResult(
        toolName: toolName,
        success: false,
        errorMessage:
            'Tool "$toolName" requires explicit user approval before execution.',
      );
    }

    try {
      return await tool.execute(ownerId: ownerId, args: args);
    } catch (error) {
      return ToolResult(
        toolName: toolName,
        success: false,
        errorMessage: error.toString(),
      );
    }
  }
}

/// Registers the 10 real local repository tools for Phase 6.
ToolRegistry createDefaultToolRegistry({
  required FarmRepository farmRepository,
  required PlotRepository plotRepository,
  required CropRepository cropRepository,
  required TaskRepository taskRepository,
  required FinanceRepository financeRepository,
  required AgentActivityRepository agentActivityRepository,
  required AgentAuditRepository agentAuditRepository,
  required SqliteNotificationRepository notificationRepository,
  required SqliteWeatherCacheRepository weatherCacheRepository,
  SqliteMarketplaceRepository? marketplaceRepository,
  OpenMeteoWeatherProvider? weatherProvider,
  SqliteServicesRepository? servicesRepository,
  SoilAndWaterRepository? soilAndWaterRepository,
  UserRepository? userRepository,
  ConversationSessionMemory? sessionMemory,
}) {
  final ToolRegistry registry = ToolRegistry();
  registry
    ..register(_ReadFarmInfoTool(farmRepository, plotRepository))
    ..register(_ReadCropRecordsTool(cropRepository))
    ..register(_ReadFarmingTasksTool(taskRepository))
    ..register(_CreateFarmingTaskTool(taskRepository, farmRepository))
    ..register(_UpdateFarmingTaskTool(taskRepository))
    ..register(_ReadCachedWeatherTool(weatherCacheRepository))
    ..register(
      _GetLiveWeatherForecastTool(
        farmRepository,
        weatherCacheRepository,
        weatherProvider,
      ),
    )
    ..register(_ReadFinancialSummaryTool(financeRepository))
    ..register(_ReadMonthlyExpensesTool(financeRepository))
    ..register(const _CalculateEmiTool())
    ..register(const _GoBackTool())
    ..register(const _TtsSpeakTool())
    ..register(_RecordRecommendationTool(agentAuditRepository))
    ..register(_RecordAgentActivityTool(agentActivityRepository))
    ..register(_CreateNotificationEventTool(notificationRepository));

  if (sessionMemory != null) {
    registry
      ..register(_ConversationMemoryReadTool(sessionMemory))
      ..register(_MemoryDeleteTool(sessionMemory));
  }
  if (userRepository != null) {
    registry
      ..register(_UserPreferenceWriteTool(userRepository))
      ..register(_ProfileOrFarmUpdateTool(userRepository, farmRepository));
  }
  if (marketplaceRepository != null) {
    registry
      ..register(_CreateWasteListingDraftTool(marketplaceRepository))
      ..register(_PublishWasteListingTool(marketplaceRepository))
      ..register(_CreateProduceListingDraftTool(marketplaceRepository))
      ..register(_ReadWasteListingsTool(marketplaceRepository))
      ..register(_ReadBuyerRequirementsTool(marketplaceRepository))
      ..register(_ReadEquipmentListingsTool(marketplaceRepository))
      ..register(_CheckEquipmentAvailabilityTool(marketplaceRepository))
      ..register(_ReadColdStorageListingsTool(marketplaceRepository))
      ..register(_GetMarketplaceRequestsTool(marketplaceRepository))
      ..register(_MatchBuyersForProduceTool(marketplaceRepository, cropRepository))
      ..register(_FindAvailableWorkersTool(marketplaceRepository))
      ..register(_HireFarmWorkerTool(marketplaceRepository))
      ..register(_SendMarketplaceInquiryTool(marketplaceRepository));
  }
  if (servicesRepository != null) {
    final DataGovMandiPriceProvider mandi = DataGovMandiPriceProvider(
      servicesRepository: servicesRepository,
      notificationRepository: notificationRepository,
    );
    final YoutubeVideoService yt =
        YoutubeVideoService(servicesRepository: servicesRepository);
    final GovernmentSchemeService schemeSvc = GovernmentSchemeService(
      servicesRepository: servicesRepository,
      notificationRepository: notificationRepository,
    );
    registry
      ..register(_SearchGovernmentSchemesTool(servicesRepository))
      ..register(_GetSchemeDetailsTool(servicesRepository))
      ..register(_CheckSchemeEligibilityTool(servicesRepository, farmRepository, schemeSvc))
      ..register(_GetSchemeUpdatesTool(schemeSvc, farmRepository))
      ..register(_GetSchemeApplicationRequirementsTool(servicesRepository))
      ..register(_ReadInsuranceRecordsTool(servicesRepository))
      ..register(_GetMandiPricesTool(servicesRepository, mandi, farmRepository, cropRepository))
      ..register(_CompareMandiPricesTool(servicesRepository))
      ..register(_GetPriceHistoryTool(servicesRepository))
      ..register(_GetRelevantMarketsTool(servicesRepository, farmRepository))
      ..register(_CreatePriceAlertTool(servicesRepository))
      ..register(_SearchFarmingVideosTool(yt))
      ..register(_RecommendLearningContentTool(yt, cropRepository, taskRepository));
  }
  if (soilAndWaterRepository != null) {
    registry
      ..register(
        _ReadSoilAndWaterProfileTool(farmRepository, soilAndWaterRepository),
      )
      ..register(
        _GetIrrigationRecommendationTool(
          farmRepository,
          soilAndWaterRepository,
          weatherCacheRepository,
          weatherProvider,
        ),
      );
  }
  return registry;
}

class _ReadFarmInfoTool implements AgentTool {
  const _ReadFarmInfoTool(this._farmRepo, this._plotRepo);
  final FarmRepository _farmRepo;
  final PlotRepository _plotRepo;

  @override
  String get name => 'read_farm_info';
  @override
  String get description => 'Reads owned farms and plots from SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<Farm> farms = await _farmRepo.listByOwner(ownerId);
    final List<FarmPlot> plots = await _plotRepo.listByOwner(ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'farms': farms, 'plots': plots},
      message: 'Loaded ${farms.length} farm(s) and ${plots.length} plot(s).',
    );
  }
}

class _ReadCropRecordsTool implements AgentTool {
  const _ReadCropRecordsTool(this._cropRepo);
  final CropRepository _cropRepo;

  @override
  String get name => 'read_crop_records';
  @override
  String get description => 'Reads owned crop records from SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? farmId = args['farmId'] as String?;
    final List<CropRecord> crops = farmId != null
        ? await _cropRepo.listByFarm(farmId, ownerId: ownerId)
        : await _cropRepo.listByOwner(ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: crops,
      message: 'Loaded ${crops.length} crop record(s).',
    );
  }
}

class _ReadFarmingTasksTool implements AgentTool {
  const _ReadFarmingTasksTool(this._taskRepo);
  final TaskRepository _taskRepo;

  @override
  String get name => 'read_farming_tasks';
  @override
  String get description => 'Reads owned farming tasks from SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? farmId = args['farmId'] as String?;
    final List<FarmingTask> tasks = farmId != null
        ? await _taskRepo.listByFarm(farmId, ownerId: ownerId)
        : await _taskRepo.listByOwner(ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: tasks,
      message: 'Loaded ${tasks.length} farming task(s).',
    );
  }
}

class _CreateFarmingTaskTool implements AgentTool {
  const _CreateFarmingTaskTool(this._taskRepo, this._farmRepo);
  final TaskRepository _taskRepo;
  final FarmRepository _farmRepo;

  @override
  String get name => 'create_farming_task';
  @override
  String get description =>
      'Creates a farming task in SQLite after explicit user approval.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? farmId = args['farmId'] as String?;
    final String? title = args['title'] as String?;
    if (farmId == null || title == null || title.trim().isEmpty) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'farmId and title are required.',
      );
    }
    final Farm? farm = await _farmRepo.findById(farmId, ownerId: ownerId);
    if (farm == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Farm not found for authenticated owner.',
      );
    }

    final DateTime dueAt = args['dueAtIso'] is String
        ? DateTime.parse(args['dueAtIso']! as String).toUtc()
        : DateTime.now().add(const Duration(days: 1)).toUtc();

    final FarmingTask created = await _taskRepo.createTask(
      FarmingTask(
        ownerId: ownerId,
        farmId: farmId,
        plotId: args['plotId'] as String?,
        cropRecordId: args['cropRecordId'] as String?,
        title: title.trim(),
        description: args['description'] as String?,
        category: (args['category'] as String?) ?? 'crop_inspection',
        priority: TaskPriority.fromString(args['priority'] as String?),
        dueAt: dueAt,
        isAgentSuggested: true,
      ),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: created,
      message: 'Created task "${created.title}" in Daily Farming Tasks.',
    );
  }
}

class _UpdateFarmingTaskTool implements AgentTool {
  const _UpdateFarmingTaskTool(this._taskRepo);
  final TaskRepository _taskRepo;

  @override
  String get name => 'update_farming_task';
  @override
  String get description =>
      'Updates an existing farming task status or due date after user approval.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? taskId = args['taskId'] as String?;
    if (taskId == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'taskId is required.',
      );
    }
    final FarmingTask? existing =
        await _taskRepo.findById(taskId, ownerId: ownerId);
    if (existing == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Task not found for authenticated owner.',
      );
    }
    final FarmingTask updated = await _taskRepo.updateTask(
      existing.copyWith(
        status: args['status'] is String
            ? TaskStatus.fromString(args['status'] as String)
            : existing.status,
        dueAt: args['dueAtIso'] is String
            ? DateTime.parse(args['dueAtIso']! as String).toUtc()
            : existing.dueAt,
      ),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: updated,
      message: 'Updated task "${updated.title}".',
    );
  }
}

class _ReadCachedWeatherTool implements AgentTool {
  const _ReadCachedWeatherTool(this._weatherRepo);
  final SqliteWeatherCacheRepository _weatherRepo;

  @override
  String get name => 'read_cached_weather';
  @override
  String get description =>
      'Reads cached weather from SQLite with explicit staleness metadata.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final WeatherCache? cache = await _weatherRepo.getLatestForFarm(
      ownerId: ownerId,
      farmId: args['farmId'] as String?,
    );
    if (cache == null) {
      return ToolResult.unavailable(
        name,
        'No cached weather data available locally. Live weather feed is not connected.',
      );
    }
    final bool stale = cache.isStaleAt(DateTime.now().toUtc());
    return ToolResult(
      toolName: name,
      success: true,
      data: cache,
      message: stale
          ? 'Cached weather found (STALE, fetched ${cache.fetchedAt.toIso8601String()}).'
          : 'Cached weather found (valid until ${cache.expiresAt.toIso8601String()}).',
    );
  }
}

class _ReadFinancialSummaryTool implements AgentTool {
  const _ReadFinancialSummaryTool(this._financeRepo);
  final FinanceRepository _financeRepo;

  @override
  String get name => 'read_financial_summary';
  @override
  String get description => 'Reads owned expense and income totals (paise).';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? farmId = args['farmId'] as String?;
    final int expensesPaise;
    final int incomePaise;
    if (farmId != null) {
      expensesPaise =
          await _financeRepo.totalExpensesPaiseByFarm(farmId, ownerId: ownerId);
      incomePaise =
          await _financeRepo.totalIncomePaiseByFarm(farmId, ownerId: ownerId);
    } else {
      final expenses = await _financeRepo.listExpensesByOwner(ownerId);
      final income = await _financeRepo.listIncomeByOwner(ownerId);
      expensesPaise = expenses.fold<int>(0, (int s, e) => s + e.amountPaise);
      incomePaise = income.fold<int>(0, (int s, e) => s + e.amountPaise);
    }
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, int>{
        'expensesPaise': expensesPaise,
        'incomePaise': incomePaise,
      },
      message:
          'Loaded financial totals: expenses $expensesPaise paise, income $incomePaise paise.',
    );
  }
}

class _RecordRecommendationTool implements AgentTool {
  const _RecordRecommendationTool(this._auditRepo);
  final AgentAuditRepository _auditRepo;

  @override
  String get name => 'record_recommendation';
  @override
  String get description => 'Persists an AgentRecommendation in SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.lowRiskLocal;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final AgentRecommendation? rec =
        args['recommendation'] as AgentRecommendation?;
    if (rec == null || rec.ownerId != ownerId) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Valid owner-scoped AgentRecommendation is required.',
      );
    }
    await _auditRepo.saveRecommendation(rec);
    return ToolResult(
      toolName: name,
      success: true,
      data: rec,
      message: 'Recommendation recorded.',
    );
  }
}

class _RecordAgentActivityTool implements AgentTool {
  const _RecordAgentActivityTool(this._activityRepo);
  final AgentActivityRepository _activityRepo;

  @override
  String get name => 'record_agent_activity';
  @override
  String get description => 'Persists an AgentActivity audit row in SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.lowRiskLocal;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final AgentActivity? activity = args['activity'] as AgentActivity?;
    if (activity == null || activity.ownerId != ownerId) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Valid owner-scoped AgentActivity is required.',
      );
    }
    await _activityRepo.logActivity(activity);
    return ToolResult(
      toolName: name,
      success: true,
      data: activity,
      message: 'Agent activity logged.',
    );
  }
}

class _CreateNotificationEventTool implements AgentTool {
  const _CreateNotificationEventTool(this._notificationRepo);
  final SqliteNotificationRepository _notificationRepo;

  @override
  String get name => 'create_notification_event';
  @override
  String get description => 'Stores a local NotificationRecord in SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.lowRiskLocal;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? title = args['title'] as String?;
    final String? body = args['body'] as String?;
    if (title == null || body == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'title and body are required.',
      );
    }
    final NotificationRecord record =
        await _notificationRepo.createNotification(
      NotificationRecord(
        ownerId: ownerId,
        userId: ownerId,
        title: title,
        body: body,
        category: (args['category'] as String?) ?? 'agent_alert',
      ),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: record,
      message: 'Notification event created.',
    );
  }
}


class _CreateWasteListingDraftTool implements AgentTool {
  const _CreateWasteListingDraftTool(this._repo);
  final SqliteMarketplaceRepository _repo;

  @override
  String get name => 'create_waste_listing_draft';
  @override
  String get description =>
      'Creates a local Waste-to-Wealth listing draft (or pending_sync when offline) after user approval.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String wasteType = (args['wasteType'] as String?) ?? 'crop_residue';
    final String reusePathway =
        (args['reusePathway'] as String?) ?? 'composting';
    final double qty = (args['quantityKg'] as num?)?.toDouble() ?? 0;
    if (qty <= 0) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Positive quantityKg is required for a waste listing.',
      );
    }
    final WasteListing created = await _repo.createWasteListing(
      WasteListing(
        ownerId: ownerId,
        farmId: args['farmId'] as String?,
        cropRecordId: args['cropRecordId'] as String?,
        title: (args['title'] as String?) ?? 'Recoverable Agricultural Waste',
        wasteType: wasteType,
        reusePathway: reusePathway,
        quantityKg: qty,
        recoverableQuantity: qty,
        contaminationStatus:
            (args['contaminationStatus'] as String?) ?? 'unknown',
        pricePaise: (args['pricePaise'] as int?) ?? 0,
        locationName: args['locationName'] as String?,
        description: args['description'] as String?,
        status: (args['status'] as String?) ?? 'pending_sync',
      ),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: created,
      message:
          'Created Waste-to-Wealth listing "${created.title ?? created.wasteType}" (${created.quantityKg.toStringAsFixed(1)} kg, status: ${created.status}).',
    );
  }
}

class _CreateProduceListingDraftTool implements AgentTool {
  const _CreateProduceListingDraftTool(this._repo);
  final SqliteMarketplaceRepository _repo;

  @override
  String get name => 'create_produce_listing_draft';
  @override
  String get description =>
      'Creates a local Produce listing draft after explicit user approval.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? cropName = args['cropName'] as String?;
    final double qty = (args['quantityKg'] as num?)?.toDouble() ?? 0;
    if (cropName == null || qty <= 0) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'cropName and positive quantityKg are required.',
      );
    }
    final ProduceListing created = await _repo.createProduceListing(
      ProduceListing(
        ownerId: ownerId,
        farmId: args['farmId'] as String?,
        cropName: cropName,
        variety: args['variety'] as String?,
        quantityKg: qty,
        pricePerKgPaise: (args['pricePerKgPaise'] as int?) ?? 0,
        locationName: args['locationName'] as String?,
        status: (args['status'] as String?) ?? 'draft',
      ),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: created,
      message: 'Created produce listing draft for ${created.cropName}.',
    );
  }
}

class _ReadWasteListingsTool implements AgentTool {
  const _ReadWasteListingsTool(this._repo);
  final SqliteMarketplaceRepository _repo;

  @override
  String get name => 'read_waste_listings';
  @override
  String get description => 'Reads owned Waste-to-Wealth listings from SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<WasteListing> items = await _repo.listWasteListingsByOwner(ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: items,
      message: 'Loaded ${items.length} waste listing(s).',
    );
  }
}

class _ReadBuyerRequirementsTool implements AgentTool {
  const _ReadBuyerRequirementsTool(this._repo);
  final SqliteMarketplaceRepository _repo;

  @override
  String get name => 'read_buyer_requirements';
  @override
  String get description => 'Reads open buyer requirements from SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<BuyerRequirement> reqs =
        await _repo.listOpenBuyerRequirements(ownerId: ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: reqs,
      message: 'Loaded ${reqs.length} buyer requirement(s).',
    );
  }
}

class _ReadEquipmentListingsTool implements AgentTool {
  const _ReadEquipmentListingsTool(this._repo);
  final SqliteMarketplaceRepository _repo;

  @override
  String get name => 'read_equipment_listings';
  @override
  String get description => 'Reads equipment listings from SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<EquipmentListing> items =
        await _repo.listEquipmentListings(ownerId: ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: items,
      message: 'Loaded ${items.length} equipment listing(s).',
    );
  }
}

class _ReadColdStorageListingsTool implements AgentTool {
  const _ReadColdStorageListingsTool(this._repo);
  final SqliteMarketplaceRepository _repo;

  @override
  String get name => 'read_cold_storage_listings';
  @override
  String get description => 'Reads cold storage listings from SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<ColdStorageListing> items =
        await _repo.listColdStorageListings(ownerId: ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: items,
      message: 'Loaded ${items.length} cold storage listing(s).',
    );
  }
}

class _GetLiveWeatherForecastTool implements AgentTool {
  const _GetLiveWeatherForecastTool(
    this._farmRepo,
    this._cacheRepo,
    this._provider,
  );

  final FarmRepository _farmRepo;
  final SqliteWeatherCacheRepository _cacheRepo;
  final OpenMeteoWeatherProvider? _provider;

  @override
  String get name => 'get_live_weather_forecast';
  @override
  String get description =>
      'Fetches live or cached Open-Meteo weather for the farmer location.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<Farm> farms = await _farmRepo.listByOwner(ownerId);
    final Farm? target = farms.where((Farm f) => !f.isArchived).firstOrNull;
    if (target == null) {
      return ToolResult(
        toolName: name,
        success: true,
        data: const <String, Object?>{'missing_location': true},
        message: 'No registered farm found to fetch weather for.',
      );
    }
    if (target.latitude == null || target.longitude == null) {
      return ToolResult(
        toolName: name,
        success: true,
        data: <String, Object?>{
          'missing_coordinates': true,
          'farm_name': target.name,
          'location_name': target.locationName,
        },
        message:
            'Farm "${target.name}" has no GPS coordinates set. Ask the farmer to add latitude/longitude in My Farm.',
      );
    }
    if (_provider != null) {
      final weather = await _provider.fetchLatest(
        locationKey: target.locationName,
        latitude: target.latitude,
        longitude: target.longitude,
        ownerId: ownerId,
        farmId: target.id,
      );
      if (weather != null) {
        return ToolResult(
          toolName: name,
          success: true,
          data: <String, Object?>{
            'farm_name': target.name,
            'location_name': weather.locationKey,
            'temperature_c': weather.temperatureC,
            'humidity_pct': weather.humidityPct,
            'rainfall_mm': weather.rainfallMm,
            'is_stale': weather.isStale,
            'fetched_at_utc': weather.fetchedAtUtc.toIso8601String(),
          },
          message:
              'Weather for ${weather.locationKey}: ${weather.temperatureC?.toStringAsFixed(1) ?? '--'}°C, '
              'humidity ${weather.humidityPct?.toStringAsFixed(0) ?? '--'}%, '
              'rain ${weather.rainfallMm?.toStringAsFixed(1) ?? '0.0'} mm.',
        );
      }
    }
    final WeatherCache? cached =
        await _cacheRepo.getLatestForFarm(ownerId: ownerId, farmId: target.id);
    if (cached == null) {
      return ToolResult(
        toolName: name,
        success: true,
        data: const <String, Object?>{'weather_unavailable': true},
        message: 'No live or cached weather data available right now.',
      );
    }
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'farm_name': target.name,
        'location_name': cached.locationKey,
        'temperature_c': cached.temperatureC,
        'humidity_pct': cached.humidityPct,
        'rainfall_mm': cached.rainfallMm,
        'is_stale': cached.isStaleAt(DateTime.now().toUtc()),
      },
      message: 'Loaded cached weather for ${cached.locationKey}.',
    );
  }
}

class _ReadMonthlyExpensesTool implements AgentTool {
  const _ReadMonthlyExpensesTool(this._financeRepo);
  final FinanceRepository _financeRepo;

  @override
  String get name => 'read_monthly_expenses';
  @override
  String get description =>
      'Computes deterministic monthly expense total in INR from SQLite records.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final DateTime now = DateTime.now();
    final List<ExpenseRecord> all =
        await _financeRepo.listExpensesByOwner(ownerId);
    final List<ExpenseRecord> monthly = all.where((ExpenseRecord e) {
      final DateTime local = e.incurredAt.toLocal();
      return local.year == now.year && local.month == now.month;
    }).toList();

    final int totalPaise = monthly.fold<int>(
      0,
      (int sum, ExpenseRecord e) => sum + e.amountPaise,
    );
    final double totalRupees = totalPaise / 100.0;

    final Map<String, int> byCategoryPaise = <String, int>{};
    for (final ExpenseRecord e in monthly) {
      byCategoryPaise[e.category] =
          (byCategoryPaise[e.category] ?? 0) + e.amountPaise;
    }

    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'month': '${now.year}-${now.month.toString().padLeft(2, '0')}',
        'expense_count': monthly.length,
        'total_paise': totalPaise,
        'total_inr': totalRupees,
        'categories_inr': byCategoryPaise.map(
          (String k, int v) => MapEntry<String, double>(k, v / 100.0),
        ),
      },
      message:
          'Recorded ${monthly.length} expense(s) this month totaling ₹${totalRupees.toStringAsFixed(2)}.',
    );
  }
}

class _SearchGovernmentSchemesTool implements AgentTool {
  const _SearchGovernmentSchemesTool(this._servicesRepo);
  final SqliteServicesRepository _servicesRepo;

  @override
  String get name => 'search_government_schemes';
  @override
  String get description =>
      'Searches locally available government agricultural schemes.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<GovernmentScheme> schemes = await _servicesRepo.listSchemes();
    final String query =
        ((args['query'] as String?) ?? '').trim().toLowerCase();
    final List<GovernmentScheme> filtered = query.isEmpty
        ? schemes
        : schemes
            .where(
              (GovernmentScheme s) =>
                  s.title.toLowerCase().contains(query) ||
                  s.summary.toLowerCase().contains(query) ||
                  s.schemeCode.toLowerCase().contains(query),
            )
            .toList();
    return ToolResult(
      toolName: name,
      success: true,
      data: filtered
          .map(
            (GovernmentScheme s) => <String, Object?>{
              'code': s.schemeCode,
              'title': s.title,
              'summary': s.summary,
              'eligibility': s.eligibilityCriteria,
            },
          )
          .toList(),
      message:
          'Found ${filtered.length} government scheme(s): ${filtered.map((s) => s.title).join(', ')}.',
    );
  }
}

class _ReadInsuranceRecordsTool implements AgentTool {
  const _ReadInsuranceRecordsTool(this._servicesRepo);
  final SqliteServicesRepository _servicesRepo;

  @override
  String get name => 'read_insurance_records';
  @override
  String get description => 'Reads farmer crop insurance records from SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<InsuranceRecord> records =
        await _servicesRepo.listInsuranceByOwner(ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: records
          .map(
            (InsuranceRecord r) => <String, Object?>{
              'provider': r.providerName,
              'policy_number': r.policyNumber,
              'status': r.status,
              'sum_insured_inr': r.sumInsuredPaise / 100.0,
            },
          )
          .toList(),
      message: 'Found ${records.length} crop insurance record(s).',
    );
  }
}

class _ReadSoilAndWaterProfileTool implements AgentTool {
  const _ReadSoilAndWaterProfileTool(this._farmRepo, this._soilWaterRepo);
  final FarmRepository _farmRepo;
  final SoilAndWaterRepository _soilWaterRepo;

  @override
  String get name => 'read_soil_and_water_profile';
  @override
  String get description =>
      'Reads soil profiles, water sources, and irrigation profiles for farms.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<Farm> farms = await _farmRepo.listByOwner(ownerId);
    final Farm? target = farms.where((Farm f) => !f.isArchived).firstOrNull;
    if (target == null) {
      return ToolResult(
        toolName: name,
        success: true,
        data: const <String, Object?>{'missing_farm': true},
        message: 'No registered farm found for soil and water profile.',
      );
    }
    final List<SoilProfile> soils =
        await _soilWaterRepo.listSoilProfilesByFarm(target.id, ownerId: ownerId);
    final List<WaterSource> waters =
        await _soilWaterRepo.listWaterSourcesByFarm(target.id, ownerId: ownerId);
    final List<IrrigationProfile> irrigations = await _soilWaterRepo
        .listIrrigationProfilesByFarm(target.id, ownerId: ownerId);

    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'farm_name': target.name,
        'soil_type': soils.isNotEmpty ? soils.first.soilType : target.soilType,
        'soil_ph': soils.isNotEmpty ? soils.first.ph : null,
        'soil_moisture_pct': soils.isNotEmpty ? soils.first.moisturePct : null,
        'water_sources': waters.map((w) => w.sourceType).toList(),
        'irrigation_method': irrigations.isNotEmpty
            ? irrigations.first.method
            : target.primaryWaterSource,
      },
      message:
          'Farm "${target.name}" has ${soils.length} soil record(s), ${waters.length} water source(s), and ${irrigations.length} irrigation profile(s).',
    );
  }
}

class _GetIrrigationRecommendationTool implements AgentTool {
  const _GetIrrigationRecommendationTool(
    this._farmRepo,
    this._soilWaterRepo,
    this._cacheRepo,
    this._weatherProvider,
  );

  final FarmRepository _farmRepo;
  final SoilAndWaterRepository _soilWaterRepo;
  final SqliteWeatherCacheRepository _cacheRepo;
  final OpenMeteoWeatherProvider? _weatherProvider;

  @override
  String get name => 'get_irrigation_recommendation';
  @override
  String get description =>
      'Generates an evidence-based irrigation recommendation using real farm, soil moisture, and weather data.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<Farm> farms = await _farmRepo.listByOwner(ownerId);
    final Farm? target = farms.where((Farm f) => !f.isArchived).firstOrNull;
    if (target == null) {
      return ToolResult(
        toolName: name,
        success: true,
        data: const <String, Object?>{'missing_farm': true},
        message: 'No farm found. Add a farm in My Farm for irrigation guidance.',
      );
    }

    final List<SoilProfile> soils =
        await _soilWaterRepo.listSoilProfilesByFarm(target.id, ownerId: ownerId);
    final List<IrrigationProfile> irrigations = await _soilWaterRepo
        .listIrrigationProfilesByFarm(target.id, ownerId: ownerId);
    final double? moisture = soils.isNotEmpty ? soils.first.moisturePct : null;

    double? rainMm;
    bool weatherStale = true;
    if (_weatherProvider != null &&
        target.latitude != null &&
        target.longitude != null) {
      final w = await _weatherProvider.fetchLatest(
        locationKey: target.locationName,
        latitude: target.latitude,
        longitude: target.longitude,
        ownerId: ownerId,
        farmId: target.id,
      );
      rainMm = w?.rainfallMm;
      weatherStale = w?.isStale ?? true;
    } else {
      final cached =
          await _cacheRepo.getLatestForFarm(ownerId: ownerId, farmId: target.id);
      rainMm = cached?.rainfallMm;
      weatherStale = cached?.isStaleAt(DateTime.now().toUtc()) ?? true;
    }

    final List<String> missing = <String>[
      if (moisture == null) 'soil_moisture_pct',
      if (rainMm == null) 'live_or_cached_rainfall',
    ];

    final String advice;
    if (rainMm != null && rainMm >= 10.0) {
      advice =
          'Hold irrigation for ${target.name} because ${rainMm.toStringAsFixed(1)} mm rainfall is recorded/forecasted.';
    } else if (moisture != null && moisture >= 65.0) {
      advice =
          'Soil moisture is ${moisture.toStringAsFixed(0)}%, so immediate irrigation is not needed.';
    } else if (moisture != null && moisture < 35.0) {
      advice =
          'Soil moisture is low (${moisture.toStringAsFixed(0)}%). Schedule irrigation using ${irrigations.isNotEmpty ? irrigations.first.method : 'your primary method'}.';
    } else {
      advice =
          'Check topsoil moisture manually before irrigating ${target.name}${missing.isNotEmpty ? ' (missing: ${missing.join(', ')})' : ''}.';
    }

    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'farm_name': target.name,
        'soil_moisture_pct': moisture,
        'rainfall_mm': rainMm,
        'weather_is_stale': weatherStale,
        'missing_fields': missing,
      },
      message: advice,
    );
  }
}

class _GetSchemeDetailsTool implements AgentTool {
  const _GetSchemeDetailsTool(this._servicesRepo);
  final SqliteServicesRepository _servicesRepo;

  @override
  String get name => 'get_scheme_details';
  @override
  String get description =>
      'Retrieves normalized official details for a specific government scheme.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String query = (args['scheme_code'] ?? args['query'] ?? '').toString().trim().toLowerCase();
    final List<GovernmentScheme> all = await _servicesRepo.listSchemes();
    final GovernmentScheme? match = all.where((GovernmentScheme s) {
      if (query.isEmpty) return true;
      return s.schemeCode.toLowerCase().contains(query) ||
          s.title.toLowerCase().contains(query);
    }).firstOrNull;
    if (match == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'No matching scheme found locally.',
      );
    }
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'scheme_code': match.schemeCode,
        'title': match.title,
        'department': match.department,
        'benefit_summary': match.benefitSummary,
        'eligibility_criteria': match.eligibilityCriteria,
        'official_application_url': match.officialApplicationUrl,
        'last_verified_date': match.lastVerifiedDate,
      },
      message: '${match.title}: ${match.benefitSummary ?? match.summary}',
    );
  }
}

class _CheckSchemeEligibilityTool implements AgentTool {
  const _CheckSchemeEligibilityTool(
    this._servicesRepo,
    this._farmRepo,
    this._schemeService,
  );
  final SqliteServicesRepository _servicesRepo;
  final FarmRepository _farmRepo;
  final GovernmentSchemeService _schemeService;

  @override
  String get name => 'check_scheme_eligibility';
  @override
  String get description =>
      'Compares farmer profile/farms against a scheme without guaranteeing approval.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String query = (args['scheme_code'] ?? args['query'] ?? '').toString().trim().toLowerCase();
    final List<GovernmentScheme> schemes = await _servicesRepo.listSchemes();
    final List<Farm> farms = await _farmRepo.listByOwner(ownerId);
    final GovernmentScheme? match = schemes.where((GovernmentScheme s) {
      if (query.isEmpty) return true;
      return s.schemeCode.toLowerCase().contains(query) ||
          s.title.toLowerCase().contains(query);
    }).firstOrNull;
    if (match == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Scheme not found.',
      );
    }
    final SchemeEligibilityStatus status = _schemeService.evaluateEligibility(
      scheme: match,
      farms: farms,
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'scheme_code': match.schemeCode,
        'eligibility_status': status.label,
        'advisory_only': true,
      },
      message:
          '${match.title}: ${status.label}. Official portal verification is required; approval is never guaranteed.',
    );
  }
}

class _GetSchemeUpdatesTool implements AgentTool {
  const _GetSchemeUpdatesTool(this._schemeService, this._farmRepo);
  final GovernmentSchemeService _schemeService;
  final FarmRepository _farmRepo;

  @override
  String get name => 'get_scheme_updates';
  @override
  String get description =>
      'Fetches official agricultural scheme updates and PIB Agriculture RSS notices.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<Farm> farms = await _farmRepo.listByOwner(ownerId);
    final String? state = farms.isNotEmpty ? farms.first.state : null;
    final SchemeFetchResult res =
        await _schemeService.fetchAndSyncSchemes(state: state, ownerId: ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'scheme_count': res.schemes.length,
        'pib_live': res.pibLive,
        'pib_updates': res.pibUpdates.take(3).toList(),
      },
      message:
          'Loaded ${res.schemes.length} official schemes${res.pibLive ? ' and ${res.pibUpdates.length} live PIB updates' : ' (cached)'}.',
    );
  }
}

class _GetSchemeApplicationRequirementsTool implements AgentTool {
  const _GetSchemeApplicationRequirementsTool(this._servicesRepo);
  final SqliteServicesRepository _servicesRepo;

  @override
  String get name => 'get_scheme_application_requirements';
  @override
  String get description =>
      'Lists required documents, process, deadlines, and official portal URL for a scheme.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String query = (args['scheme_code'] ?? args['query'] ?? '').toString().trim().toLowerCase();
    final List<GovernmentScheme> all = await _servicesRepo.listSchemes();
    final GovernmentScheme? match = all.where((GovernmentScheme s) {
      if (query.isEmpty) return true;
      return s.schemeCode.toLowerCase().contains(query) ||
          s.title.toLowerCase().contains(query);
    }).firstOrNull;
    if (match == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Scheme not found.',
      );
    }
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'scheme_code': match.schemeCode,
        'required_documents': match.requiredDocuments,
        'application_process': match.applicationProcess,
        'application_deadline': match.applicationDeadline,
        'official_application_url': match.officialApplicationUrl,
      },
      message:
          '${match.title} documents: ${match.requiredDocuments ?? 'Check official portal'}. Apply at: ${match.officialApplicationUrl ?? match.sourceUrl ?? 'official portal'}.',
    );
  }
}

class _GetMandiPricesTool implements AgentTool {
  const _GetMandiPricesTool(
    this._servicesRepo,
    this._mandiProvider,
    this._farmRepo,
    this._cropRepo,
  );
  final SqliteServicesRepository _servicesRepo;
  final DataGovMandiPriceProvider _mandiProvider;
  final FarmRepository _farmRepo;
  final CropRepository _cropRepo;

  @override
  String get name => 'get_mandi_prices';
  @override
  String get description =>
      'Retrieves AGMARKNET daily modal, min, and max mandi prices (never guaranteed selling prices).';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? commodity = (args['commodity'] as String?)?.trim();
    final List<Farm> farms = await _farmRepo.listByOwner(ownerId);
    final List<CropRecord> crops = await _cropRepo.listByOwner(ownerId);
    final String? state = (args['state'] as String?) ??
        (farms.isNotEmpty ? farms.first.state : null);
    final String? district = (args['district'] as String?) ??
        (farms.isNotEmpty ? farms.first.district : null);

    final MandiFetchResult res = await _mandiProvider.fetchPrices(
      commodity: commodity,
      state: state,
      district: district,
      prioritizeCommodities: crops.map((CropRecord c) => c.cropName).toList(),
      ownerId: ownerId,
    );

    final List<MandiPriceCache> rows = res.prices.isNotEmpty
        ? res.prices
        : await _servicesRepo.listCachedMandiPrices(query: commodity);

    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'requires_api_key': res.requiresApiKey,
        'from_cache': res.fromCache,
        'count': rows.length,
        'prices': rows.take(5).map((MandiPriceCache p) => <String, Object?>{
              'commodity': p.commodity,
              'market': p.marketName,
              'district': p.district,
              'state': p.state,
              'modal_inr': p.modalPricePaise / 100.0,
              'unit': p.unitName,
              'reported_date': p.reportedDate,
            }).toList(),
      },
      message: rows.isEmpty
          ? (res.message ?? 'No AGMARKNET mandi records available locally.')
          : 'Found ${rows.length} reported mandi records (wholesale reference only, not guaranteed selling price).',
    );
  }
}

class _CompareMandiPricesTool implements AgentTool {
  const _CompareMandiPricesTool(this._servicesRepo);
  final SqliteServicesRepository _servicesRepo;

  @override
  String get name => 'compare_mandi_prices';
  @override
  String get description =>
      'Compares reported modal prices across markets while noting transport cost considerations.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? commodity = (args['commodity'] as String?)?.trim();
    final double transportInr =
        (args['transport_cost_per_quintal'] as num?)?.toDouble() ?? 0.0;
    final List<MandiPriceCache> rows =
        await _servicesRepo.listCachedMandiPrices(query: commodity);
    if (rows.isEmpty) {
      return ToolResult(
        toolName: name,
        success: true,
        data: const <String, Object?>{'count': 0},
        message: 'No cached mandi records to compare yet.',
      );
    }
    final List<MandiPriceCache> sorted = List<MandiPriceCache>.from(rows)
      ..sort((MandiPriceCache a, MandiPriceCache b) =>
          b.modalPricePaise.compareTo(a.modalPricePaise));
    final MandiPriceCache top = sorted.first;
    final double netTopInr = (top.modalPricePaise / 100.0) - transportInr;
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'top_market': top.marketName,
        'commodity': top.commodity,
        'modal_inr': top.modalPricePaise / 100.0,
        'estimated_net_after_transport_inr': netTopInr,
        'unit': top.unitName,
      },
      message:
          'Highest reported modal price for ${top.commodity} is at ${top.marketName} (INR ${(top.modalPricePaise / 100.0).toStringAsFixed(0)}/${top.unitName}). Factor transport and mandi fees before choosing.',
    );
  }
}

class _GetPriceHistoryTool implements AgentTool {
  const _GetPriceHistoryTool(this._servicesRepo);
  final SqliteServicesRepository _servicesRepo;

  @override
  String get name => 'get_price_history';
  @override
  String get description =>
      'Returns cached historical AGMARKNET records and verified percentage change.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String commodity = (args['commodity'] as String?)?.trim() ?? '';
    if (commodity.isEmpty) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Commodity name is required for price history.',
      );
    }
    final List<MandiPriceCache> hist =
        await _servicesRepo.listHistoricalMandiPrices(
      commodity: commodity,
      marketName: args['market'] as String?,
    );
    final double? changePct = hist.isEmpty
        ? null
        : _servicesRepo.computeMandiPriceChangePct(hist.first, hist);
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'count': hist.length,
        'verified_change_pct': changePct,
      },
      message: hist.isEmpty
          ? 'No historical records cached for $commodity yet.'
          : 'Loaded ${hist.length} historical record(s) for $commodity${changePct != null ? ' (change: ${changePct.toStringAsFixed(1)}%)' : ' (no comparable prior record)'}.',
    );
  }
}

class _GetRelevantMarketsTool implements AgentTool {
  const _GetRelevantMarketsTool(this._servicesRepo, this._farmRepo);
  final SqliteServicesRepository _servicesRepo;
  final FarmRepository _farmRepo;

  @override
  String get name => 'get_relevant_markets';
  @override
  String get description =>
      'Lists markets matching the farmer\'s state/district from cached AGMARKNET data.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<Farm> farms = await _farmRepo.listByOwner(ownerId);
    final String? state = farms.isNotEmpty ? farms.first.state : null;
    final List<MandiPriceCache> rows =
        await _servicesRepo.listCachedMandiPrices(query: state);
    final List<String> markets =
        rows.map((MandiPriceCache r) => r.marketName).toSet().toList();
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'markets': markets},
      message: markets.isEmpty
          ? 'No regional markets cached yet.'
          : 'Relevant markets: ${markets.take(6).join(', ')}.',
    );
  }
}

class _CreatePriceAlertTool implements AgentTool {
  const _CreatePriceAlertTool(this._servicesRepo);
  final SqliteServicesRepository _servicesRepo;

  @override
  String get name => 'create_price_alert';
  @override
  String get description =>
      'Creates a daily AGMARKNET target-price alert for the farmer.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String commodity = (args['commodity'] as String?)?.trim() ?? '';
    if (commodity.isEmpty) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Commodity is required to create a price alert.',
      );
    }
    final double? targetInr = (args['target_price_inr'] as num?)?.toDouble();
    final MandiPriceAlert alert = await _servicesRepo.createMandiPriceAlert(
      MandiPriceAlert(
        ownerId: ownerId,
        commodity: commodity,
        marketName: (args['market'] as String?)?.trim(),
        targetPricePaise: targetInr == null ? null : (targetInr * 100).round(),
      ),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'alert_id': alert.id, 'commodity': commodity},
      message:
          'Created daily AGMARKNET price alert for $commodity${targetInr != null ? ' at INR ${targetInr.toStringAsFixed(0)}/quintal' : ''}.',
    );
  }
}

class _SearchFarmingVideosTool implements AgentTool {
  const _SearchFarmingVideosTool(this._ytService);
  final YoutubeVideoService _ytService;

  @override
  String get name => 'search_farming_videos';
  @override
  String get description =>
      'Searches YouTube Data API v3 metadata for credible agricultural learning videos.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String query = (args['query'] ?? args['topic'] ?? 'crop farming').toString();
    final String lang = (args['language'] ?? 'en').toString();
    final YoutubeSearchResult res = await _ytService.searchVideos(
      query: query,
      languageCode: lang,
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'requires_api_key': res.requiresApiKey,
        'from_cache': res.fromCache,
        'is_catalogue_search': res.isCatalogueSearch,
        'fallback_search_url': res.fallbackSearchUrl,
        'metadata_only': true,
        'videos': res.videos.take(4).map((YoutubeVideoItem v) => <String, Object?>{
              'title': v.title,
              'channel': v.channelName,
              'url': v.videoUrl,
              'published_at': v.publishedAt,
            }).toList(),
      },
      message: res.videos.isEmpty
          ? 'No matching catalogue videos; direct YouTube search link: ${res.fallbackSearchUrl ?? ''}'
          : 'Found ${res.videos.length} official agricultural video(s) from ${res.isCatalogueSearch ? 'RSS catalogue' : 'YouTube API'} (metadata only, videos were not watched).',
    );
  }
}

class _RecommendLearningContentTool implements AgentTool {
  const _RecommendLearningContentTool(
    this._ytService,
    this._cropRepo,
    this._taskRepo,
  );
  final YoutubeVideoService _ytService;
  final CropRepository _cropRepo;
  final TaskRepository _taskRepo;

  @override
  String get name => 'recommend_learning_content';
  @override
  String get description =>
      'Recommends agricultural learning videos based on active crops and tasks.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<CropRecord> crops = await _cropRepo.listByOwner(ownerId);
    final List<FarmingTask> tasks = await _taskRepo.listByOwner(ownerId);
    final YoutubeSearchResult res = await _ytService.recommendForFarmer(
      activeCrops: crops.map((CropRecord c) => c.cropName).toList(),
      activeTasks: tasks.map((FarmingTask t) => t.title).toList(),
      languageCode: (args['language'] ?? 'en').toString(),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'requires_api_key': res.requiresApiKey,
        'from_cache': res.fromCache,
        'is_catalogue_search': res.isCatalogueSearch,
        'fallback_search_url': res.fallbackSearchUrl,
        'metadata_only': true,
        'videos': res.videos.take(3).map((YoutubeVideoItem v) => <String, Object?>{
              'title': v.title,
              'channel': v.channelName,
              'url': v.videoUrl,
            }).toList(),
      },
      message: res.videos.isEmpty
          ? 'No cached videos matched; YouTube search link: ${res.fallbackSearchUrl ?? ''}'
          : 'Recommended ${res.videos.length} learning video(s) for your farm (metadata only).',
    );
  }
}

class _FindAvailableWorkersTool implements AgentTool {
  const _FindAvailableWorkersTool(this._marketplaceRepo);
  final SqliteMarketplaceRepository _marketplaceRepo;

  @override
  String get name => 'find_available_workers';
  @override
  String get description =>
      'Finds available farm workers from SQLite worker_profiles by skill or location.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String skill = (args['skill'] ?? args['query'] ?? '').toString().trim().toLowerCase();
    final Database db = await _marketplaceRepo.databaseService.database;
    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT wp.user_id, wp.skills, wp.experience_years, wp.expected_daily_wage_paise,
             wp.preferred_location, wp.is_available, u.full_name, u.district, u.state
      FROM ${DbTables.workerProfiles} wp
      INNER JOIN ${DbTables.users} u ON u.id = wp.user_id
      WHERE wp.is_deleted = 0 AND wp.is_available = 1
      ORDER BY wp.updated_at DESC
    ''');
    final List<Map<String, Object?>> filtered = rows.where((Map<String, Object?> r) {
      if (skill.isEmpty) return true;
      final String hay = '${r['skills'] ?? ''} ${r['preferred_location'] ?? ''} ${r['district'] ?? ''}'.toLowerCase();
      return hay.contains(skill);
    }).toList();

    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'count': filtered.length,
        'workers': filtered.take(5).map((Map<String, Object?> w) => <String, Object?>{
              'worker_user_id': w['user_id'],
              'name': w['full_name'],
              'skills': w['skills'],
              'location': w['preferred_location'] ?? w['district'],
              'daily_wage_inr': ((w['expected_daily_wage_paise'] as int?) ?? 0) / 100.0,
            }).toList(),
      },
      message: filtered.isEmpty
          ? 'No available farm workers found matching your criteria locally.'
          : 'Found ${filtered.length} available farm worker(s).',
    );
  }
}

class _HireFarmWorkerTool implements AgentTool {
  const _HireFarmWorkerTool(this._marketplaceRepo);
  final SqliteMarketplaceRepository _marketplaceRepo;

  @override
  String get name => 'hire_farm_worker';
  @override
  String get description =>
      'Submits a worker hiring request (requires explicit user confirmation).';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String workerUserId = (args['worker_user_id'] ?? '').toString().trim();
    if (workerUserId.isEmpty) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'worker_user_id is required to hire a worker.',
      );
    }
    final MarketplaceRequest req = await _marketplaceRepo.createMarketplaceRequest(
      MarketplaceRequest(
        ownerId: ownerId,
        requesterId: ownerId,
        listingId: workerUserId,
        listingType: 'worker_hiring',
      ),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'request_id': req.id, 'worker_user_id': workerUserId},
      message: 'Worker hiring request submitted.',
    );
  }
}

class _MatchBuyersForProduceTool implements AgentTool {
  const _MatchBuyersForProduceTool(this._marketplaceRepo, this._cropRepo);
  final SqliteMarketplaceRepository _marketplaceRepo;
  final CropRepository _cropRepo;

  @override
  String get name => 'match_buyers_for_produce';
  @override
  String get description =>
      'Matches farmer crops or produce against open buyer requirements.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    String? commodity = (args['commodity'] as String?)?.trim();
    if (commodity == null || commodity.isEmpty) {
      final List<CropRecord> crops = await _cropRepo.listByOwner(ownerId);
      if (crops.isNotEmpty) commodity = crops.first.cropName;
    }
    final List<BuyerRequirement> allReqs =
        await _marketplaceRepo.listOpenBuyerRequirements();
    final List<BuyerRequirement> reqs = commodity == null || commodity.isEmpty
        ? allReqs
        : allReqs
            .where(
              (BuyerRequirement b) => b.commodityName
                  .toLowerCase()
                  .contains(commodity!.toLowerCase()),
            )
            .toList();
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'commodity': commodity,
        'count': reqs.length,
        'buyers': reqs.take(5).map((BuyerRequirement b) => <String, Object?>{
              'requirement_id': b.id,
              'buyer_owner_id': b.ownerId,
              'commodity': b.commodityName,
              'quantity_kg': b.quantityKg,
              'location': b.locationName,
            }).toList(),
      },
      message: reqs.isEmpty
          ? 'No open buyer requirements matched${commodity != null ? ' for $commodity' : ''}.'
          : 'Matched ${reqs.length} open buyer requirement(s)${commodity != null ? ' for $commodity' : ''}.',
    );
  }
}

class _CheckEquipmentAvailabilityTool implements AgentTool {
  const _CheckEquipmentAvailabilityTool(this._marketplaceRepo);
  final SqliteMarketplaceRepository _marketplaceRepo;

  @override
  String get name => 'check_equipment_availability';
  @override
  String get description =>
      'Checks available agricultural equipment rentals by category or location.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String query = (args['category'] ?? args['query'] ?? '').toString().trim();
    final List<EquipmentListing> allItems =
        await _marketplaceRepo.listEquipmentListings(ownerId: ownerId);
    final String lowerQ = query.toLowerCase();
    final List<EquipmentListing> items = allItems
        .where(
          (EquipmentListing e) =>
              e.isAvailable &&
              (lowerQ.isEmpty ||
                  e.equipmentName.toLowerCase().contains(lowerQ) ||
                  e.category.toLowerCase().contains(lowerQ) ||
                  (e.locationName ?? '').toLowerCase().contains(lowerQ)),
        )
        .toList();
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'count': items.length,
        'equipment': items.take(5).map((EquipmentListing e) => <String, Object?>{
              'id': e.id,
              'name': e.equipmentName,
              'category': e.category,
              'location': e.locationName,
              'rate_per_hour_inr': e.hourlyRatePaise / 100.0,
            }).toList(),
      },
      message: items.isEmpty
          ? 'No available equipment rentals matched locally.'
          : 'Found ${items.length} available equipment rental(s).',
    );
  }
}

class _SendMarketplaceInquiryTool implements AgentTool {
  const _SendMarketplaceInquiryTool(this._marketplaceRepo);
  final SqliteMarketplaceRepository _marketplaceRepo;

  @override
  String get name => 'send_marketplace_inquiry';
  @override
  String get description =>
      'Sends a buyer, equipment, or cold-storage inquiry (requires explicit user confirmation).';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String listingId = (args['listing_id'] ?? '').toString().trim();
    final String targetOwnerId = (args['target_owner_id'] ?? '').toString().trim();
    if (listingId.isEmpty || targetOwnerId.isEmpty) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'listing_id and target_owner_id are required.',
      );
    }
    final MarketplaceRequest req = await _marketplaceRepo.createMarketplaceRequest(
      MarketplaceRequest(
        ownerId: ownerId,
        requesterId: ownerId,
        listingId: listingId,
        listingType: (args['listing_type'] ?? 'marketplace_inquiry').toString(),
      ),
    );
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'request_id': req.id},
      message: 'Marketplace inquiry sent.',
    );
  }
}

class _CalculateEmiTool implements AgentTool {
  const _CalculateEmiTool();

  @override
  String get name => 'calculate_emi';
  @override
  String get description =>
      'Calculates monthly loan EMI under stated principal, annual rate, and tenure assumptions.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final double principal = (args['principal_inr'] as num?)?.toDouble() ?? 0;
    final double annualRate = (args['annual_rate_pct'] as num?)?.toDouble() ?? 0;
    final int months = (args['tenure_months'] as num?)?.toInt() ?? 0;
    if (principal <= 0 || months <= 0) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Positive principal_inr and tenure_months are required.',
      );
    }
    final double emi;
    if (annualRate <= 0) {
      emi = principal / months;
    } else {
      final double r = annualRate / 12.0 / 100.0;
      final double factor = math.pow(1 + r, months).toDouble();
      emi = (principal * r * factor) / (factor - 1);
    }
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'principal_inr': principal,
        'annual_rate_pct': annualRate,
        'tenure_months': months,
        'monthly_emi_inr': double.parse(emi.toStringAsFixed(2)),
        'hypothetical_calculation': true,
      },
      message:
          'Monthly EMI is INR ${emi.toStringAsFixed(2)} for $months months at ${annualRate.toStringAsFixed(1)}% annual rate (hypothetical arithmetic only).',
    );
  }
}

class _ConversationMemoryReadTool implements AgentTool {
  const _ConversationMemoryReadTool(this._memory);
  final ConversationSessionMemory _memory;

  @override
  String get name => 'conversation_memory_read';
  @override
  String get description =>
      'Reads authorized session conversation turns and farmer facts for the current owner.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<Map<String, String>> turns = _memory.historyFor(ownerId);
    final List<String> facts = _memory.factsFor(ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'turn_count': turns.length,
        'turns': turns,
        'facts': facts,
      },
      message: turns.isEmpty && facts.isEmpty
          ? 'No prior conversation history recorded for this session.'
          : 'Loaded ${turns.length} conversation turn(s) and ${facts.length} remembered fact(s).',
    );
  }
}

class _MemoryDeleteTool implements AgentTool {
  const _MemoryDeleteTool(this._memory);
  final ConversationSessionMemory _memory;

  @override
  String get name => 'memory_delete';
  @override
  String get description =>
      'Clears session-level conversation memory for the active owner without deleting farm records.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.lowRiskLocal;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    _memory.clearOwner(ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: const <String, Object?>{'session_memory_cleared': true},
      message:
          'Session conversation memory cleared for your account. Your stored farm and crop records remain intact.',
    );
  }
}

class _UserPreferenceWriteTool implements AgentTool {
  const _UserPreferenceWriteTool(this._userRepo);
  final UserRepository _userRepo;

  @override
  String get name => 'user_preference_write';
  @override
  String get description =>
      'Updates the authenticated user preferred language (en, hi, or mr) in SQLite.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.lowRiskLocal;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String lang =
        (args['language_code'] ?? args['language'] ?? '').toString().trim().toLowerCase();
    if (!<String>{'en', 'hi', 'mr'}.contains(lang)) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Unsupported language_code. Allowed: en, hi, mr.',
      );
    }
    final UserModel? user = await _userRepo.findById(ownerId);
    if (user == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Authenticated user record not found.',
      );
    }
    final UserModel updated = user.copyWith(preferredLanguage: lang);
    await _userRepo.updateUser(updated);
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'preferred_language_code': lang},
      message: 'Updated preferred language to $lang.',
    );
  }
}

class _ProfileOrFarmUpdateTool implements AgentTool {
  const _ProfileOrFarmUpdateTool(this._userRepo, this._farmRepo);
  final UserRepository _userRepo;
  final FarmRepository _farmRepo;

  @override
  String get name => 'profile_or_farm_update';
  @override
  String get description =>
      'Updates authenticated user profile or farm details after explicit user confirmation.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String? farmId = args['farm_id'] as String?;
    final double? totalArea = (args['total_area'] as num?)?.toDouble();
    final String? district = args['district'] as String?;
    final String? state = args['state'] as String?;

    if (farmId != null && farmId.trim().isNotEmpty) {
      final Farm? farm = await _farmRepo.findById(farmId.trim(), ownerId: ownerId);
      if (farm == null) {
        return ToolResult(
          toolName: name,
          success: false,
          errorMessage: 'Farm not found in authenticated owner scope.',
        );
      }
      final Farm updated = farm.copyWith(
        totalArea: totalArea ?? farm.totalArea,
        district: district ?? farm.district,
        state: state ?? farm.state,
      );
      await _farmRepo.updateFarm(updated);
      return ToolResult(
        toolName: name,
        success: true,
        data: <String, Object?>{'farm_id': updated.id, 'total_area': updated.totalArea},
        message: 'Updated farm "${updated.name}".',
      );
    }

    final UserModel? user = await _userRepo.findById(ownerId);
    if (user == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'User record not found.',
      );
    }
    final UserModel updated = user.copyWith(
      district: district ?? user.district,
      state: state ?? user.state,
    );
    await _userRepo.updateUser(updated);
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'user_id': updated.id},
      message: 'Updated user profile details.',
    );
  }
}

class _GetMarketplaceRequestsTool implements AgentTool {
  const _GetMarketplaceRequestsTool(this._marketplaceRepo);
  final SqliteMarketplaceRepository _marketplaceRepo;

  @override
  String get name => 'get_marketplace_requests';
  @override
  String get description =>
      'Lists marketplace, equipment, cold storage, and worker hiring requests for the owner.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final List<MarketplaceRequest> reqs =
        await _marketplaceRepo.listMarketplaceRequestsByOwner(ownerId);
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{
        'count': reqs.length,
        'requests': reqs.take(10).map((MarketplaceRequest r) => <String, Object?>{
              'id': r.id,
              'listing_type': r.listingType,
              'listing_id': r.listingId,
              'status': r.status,
            }).toList(),
      },
      message: reqs.isEmpty
          ? 'No marketplace requests recorded.'
          : 'Found ${reqs.length} marketplace request(s).',
    );
  }
}

class _PublishWasteListingTool implements AgentTool {
  const _PublishWasteListingTool(this._marketplaceRepo);
  final SqliteMarketplaceRepository _marketplaceRepo;

  @override
  String get name => 'publish_waste_listing';
  @override
  String get description =>
      'Queues a verified waste draft for cloud sync (pending_sync) after explicit approval.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.consequential;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String listingId = (args['listing_id'] ?? '').toString().trim();
    final List<WasteListing> owned =
        await _marketplaceRepo.listWasteListingsByOwner(ownerId);
    final WasteListing? target = listingId.isEmpty
        ? owned.where((WasteListing w) => w.status == 'draft').firstOrNull
        : owned.where((WasteListing w) => w.id == listingId).firstOrNull;
    if (target == null) {
      return ToolResult(
        toolName: name,
        success: false,
        errorMessage: 'Matching waste draft not found in owner scope.',
      );
    }
    final WasteListing queued = target.copyWith(status: 'pending_sync');
    await _marketplaceRepo.updateWasteListing(queued);
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'listing_id': queued.id, 'status': queued.status},
      message:
          'Waste listing "${queued.title ?? queued.wasteType}" is queued as pending_sync (awaiting cloud confirmation).',
    );
  }
}

class _GoBackTool implements AgentTool {
  const _GoBackTool();

  @override
  String get name => 'go_back';
  @override
  String get description =>
      'Returns one screen back in the app navigation stack while preserving conversation.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    return ToolResult(
      toolName: name,
      success: true,
      data: const <String, Object?>{'navigation': 'go_back'},
      message: 'Returning to the previous screen.',
    );
  }
}

class _TtsSpeakTool implements AgentTool {
  const _TtsSpeakTool();

  @override
  String get name => 'tts_speak';
  @override
  String get description =>
      'Requests spoken TTS output in the specified language when supported by device voice.';
  @override
  ToolRiskLevel get riskLevel => ToolRiskLevel.readOnly;

  @override
  Future<ToolResult> execute({
    required String ownerId,
    required Map<String, Object?> args,
  }) async {
    final String locale = (args['locale_code'] ?? args['language'] ?? 'en').toString();
    return ToolResult(
      toolName: name,
      success: true,
      data: <String, Object?>{'voice_action': 'tts_speak', 'locale_code': locale},
      message: 'Requested voice playback in $locale.',
    );
  }
}
