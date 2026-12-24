import '../../core/services/open_meteo_weather_provider.dart';
import '../../data/models/agent_model.dart';
import '../../data/models/crop_model.dart';
import '../../data/models/farm_model.dart';
import '../../data/models/finance_model.dart';
import '../../data/models/marketplace_models.dart';
import '../../data/models/service_models.dart';
import '../../data/models/supporting_models.dart';
import '../../data/models/task_model.dart';
import '../../data/repositories/repository_contracts.dart';
import '../../data/repositories/sqlite_agent_audit_repository.dart';
import '../../data/repositories/sqlite_marketplace_repository.dart';
import '../../data/repositories/sqlite_notification_repository.dart';
import '../../data/repositories/sqlite_services_repository.dart';
import '../../data/repositories/sqlite_weather_cache_repository.dart';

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
    ..register(_RecordRecommendationTool(agentAuditRepository))
    ..register(_RecordAgentActivityTool(agentActivityRepository))
    ..register(_CreateNotificationEventTool(notificationRepository));

  if (marketplaceRepository != null) {
    registry
      ..register(_CreateWasteListingDraftTool(marketplaceRepository))
      ..register(_CreateProduceListingDraftTool(marketplaceRepository))
      ..register(_ReadWasteListingsTool(marketplaceRepository))
      ..register(_ReadBuyerRequirementsTool(marketplaceRepository))
      ..register(_ReadEquipmentListingsTool(marketplaceRepository))
      ..register(_ReadColdStorageListingsTool(marketplaceRepository));
  }
  if (servicesRepository != null) {
    registry
      ..register(_SearchGovernmentSchemesTool(servicesRepository))
      ..register(_ReadInsuranceRecordsTool(servicesRepository));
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
