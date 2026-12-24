import 'dart:async';
import 'dart:convert';

import '../../app/navigation/ai_navigation_service.dart';
import '../../core/utils/uuid_generator.dart';
import '../../data/models/agent_model.dart';
import '../../data/models/crop_model.dart';
import '../../data/models/supporting_models.dart';
import '../base/agent_interface.dart';
import '../contracts/agent_contexts.dart';
import '../llm/llama_gateway_service.dart';
import '../services/farm_context_service.dart';
import 'agent_registry.dart';
import 'agricultural_event.dart';
import 'approval_manager.dart';
import 'conflict_resolver.dart';
import 'conversation_memory.dart';
import 'execution_history_service.dart';
import 'execution_plan.dart';
import 'intent_router.dart';
import 'tool_registry.dart';

/// Complete, explainable result returned by [MasterAiOrchestrator].
class OrchestrationResponse {
  const OrchestrationResponse({
    required this.plan,
    required this.summary,
    required this.agentResults,
    required this.conflictNotes,
    required this.missingDataFields,
    required this.isOfflineGenerated,
    this.pendingAction,
    this.recommendation,
    this.activity,
    this.wasDuplicateEvent = false,
    this.requestedNavigationRoute,
    this.requestedNavigationParams = const <String, Object?>{},
    this.usedLlama = false,
  });

  final ExecutionPlan plan;
  final String summary;
  final List<AgentResult> agentResults;
  final List<ConflictResolutionNote> conflictNotes;
  final List<String> missingDataFields;
  final bool isOfflineGenerated;
  final AgentAction? pendingAction;
  final AgentRecommendation? recommendation;
  final AgentActivity? activity;
  final bool wasDuplicateEvent;
  final String? requestedNavigationRoute;
  final Map<String, Object?> requestedNavigationParams;
  final bool usedLlama;
}

/// Central Master AI Orchestrator coordinating intent routing, farm context
/// retrieval, bounded execution planning, multi-agent collaboration, conflict
/// resolution, approval gating, and SQLite audit persistence.
class MasterAiOrchestrator {
  MasterAiOrchestrator({
    required this.farmContextService,
    required this.agentRegistry,
    required this.toolExecutor,
    required this.approvalManager,
    required this.historyService,
    this.intentRouter = const DeterministicIntentRouter(),
    this.eventProcessor,
    this.planner = const ExecutionPlanner(),
    this.conflictResolver = const RecommendationConflictResolver(),
    this.stepTimeout = const Duration(seconds: 10),
    this.llamaGateway,
    ConversationSessionMemory? memory,
  })  : _eventProcessor = eventProcessor ?? AgriculturalEventProcessor(),
        memory = memory ?? ConversationSessionMemory();

  final FarmContextService farmContextService;
  final AgentRegistry agentRegistry;
  final ToolExecutor toolExecutor;
  final ApprovalManager approvalManager;
  final ExecutionHistoryService historyService;
  final IntentClassifier intentRouter;
  final AgriculturalEventProcessor? eventProcessor;
  final AgriculturalEventProcessor _eventProcessor;
  final ExecutionPlanner planner;
  final RecommendationConflictResolver conflictResolver;
  final Duration stepTimeout;
  final LlamaGatewayService? llamaGateway;
  final ConversationSessionMemory memory;

  /// Handles a natural-language agricultural request from the authenticated user.
  Future<OrchestrationResponse> handleUserRequest({
    required String userId,
    required String activeRoleId,
    required String requestText,
    required bool isOffline,
    String? farmId,
    String localeCode = 'en',
    Map<String, Object?> extraMetadata = const <String, Object?>{},
  }) async {
    if (llamaGateway != null && !isOffline && extraMetadata.isEmpty) {
      try {
        final OrchestrationResponse? llamaRes = await _handleViaLlama(
          userId: userId,
          activeRoleId: activeRoleId,
          requestText: requestText,
          farmId: farmId,
          localeCode: localeCode,
        );
        if (llamaRes != null) {
          return llamaRes;
        }
      } on LlamaUnavailableException {
        // Fall back cleanly to deterministic offline orchestrator below.
      }
    }

    final IntentMatchResult intentResult =
        await intentRouter.classify(requestText);

    if (intentResult.isUnknown) {
      final DigitalFarmContextBundle offlineBundle =
          await farmContextService.buildContext(
        userId: userId,
        activeRoleId: activeRoleId,
        isOffline: isOffline,
        farmId: farmId,
        localeCode: localeCode,
      );
      final String? greetingOrFaq = _buildLocalizedOfflineFallback(
        requestText: requestText,
        localeCode: localeCode,
        bundle: offlineBundle,
        llamaUnavailable: !isOffline && llamaGateway != null,
      );
      if (greetingOrFaq != null) {
        final ExecutionPlan fallbackPlan = ExecutionPlan(
          userId: userId,
          farmId: offlineBundle.agentContext.farmContext?.farmId ?? farmId,
          requestText: requestText,
          intentResult: intentResult,
          selectedAgents: const <AgentDomain>[],
          steps: <ExecutionStep>[],
          status: ExecutionStatus.completed,
          completedAt: DateTime.now().toUtc(),
        );
        return OrchestrationResponse(
          plan: fallbackPlan,
          summary: greetingOrFaq,
          agentResults: const <AgentResult>[],
          conflictNotes: const <ConflictResolutionNote>[],
          missingDataFields: offlineBundle.missingDataFields,
          isOfflineGenerated: true,
        );
      }

      final ExecutionPlan emptyPlan = ExecutionPlan(
        userId: userId,
        farmId: farmId,
        requestText: requestText,
        intentResult: intentResult,
        selectedAgents: const <AgentDomain>[],
        steps: <ExecutionStep>[],
        status: ExecutionStatus.failed,
        completedAt: DateTime.now().toUtc(),
      );
      final AgentActivity activity = AgentActivity(
        ownerId: userId,
        agentId: 'master_orchestrator',
        triggerType: 'user_query',
        farmId: farmId,
        recommendation:
            'Unable to classify agricultural intent deterministically.',
        decisionSummary:
            'Unknown intent for request. No tools or agents executed.',
        actionStatus: 'unknown_intent',
        isOfflineGenerated: isOffline,
      );
      await historyService.recordOrchestrationRun(
        activity: activity,
        logs: <AgentExecutionLog>[
          AgentExecutionLog(
            ownerId: userId,
            agentId: 'master_orchestrator',
            activityId: activity.id,
            logLevel: 'warn',
            message: 'Deterministic intent router returned unknown.',
          ),
        ],
      );
      return OrchestrationResponse(
        plan: emptyPlan,
        summary:
            'I could not reliably match your request to a supported agricultural workflow. Try asking about crop inspection tasks, irrigation, disease symptoms, harvest, mandi prices, or waste recycling.',
        agentResults: const <AgentResult>[],
        conflictNotes: const <ConflictResolutionNote>[],
        missingDataFields: const <String>[],
        isOfflineGenerated: isOffline,
        activity: activity,
      );
    }

    final bool hasMlDisease = extraMetadata.containsKey('diseasePrediction');
    final List<AgentDomain> selectedDomains = hasMlDisease
        ? const <AgentDomain>[
            AgentDomain.cropIntelligence,
            AgentDomain.weatherAndWater,
            AgentDomain.farmOperations,
          ]
        : intentResult.allIntents
            .expand(DeterministicIntentRouter.domainsForIntent)
            .toSet()
            .toList();

    final bool wantsTaskCreation = hasMlDisease ||
        intentResult.primaryIntent == AgriculturalIntent.dailyFarmingTasks ||
        intentResult.secondaryIntents
            .contains(AgriculturalIntent.dailyFarmingTasks);

    final ExecutionPlan plan = planner.buildPlan(
      userId: userId,
      farmId: farmId,
      requestText: requestText,
      intentResult: intentResult,
      selectedAgents: selectedDomains,
      includesTaskMutation: wantsTaskCreation,
    );

    return _executePlan(
      plan: plan,
      userId: userId,
      activeRoleId: activeRoleId,
      isOffline: isOffline,
      farmId: farmId,
      localeCode: localeCode,
      triggerType: hasMlDisease ? 'ml_disease_screening' : 'user_query',
      wantsTaskCreation: wantsTaskCreation,
      eventPayload: extraMetadata,
    );
  }

  /// Processes a structured [AgriculturalEvent] with deduplication.
  Future<OrchestrationResponse> handleEvent({
    required AgriculturalEvent event,
    required String activeRoleId,
    required bool isOffline,
    String localeCode = 'en',
  }) async {
    if (!_eventProcessor.markProcessedIfNew(event)) {
      final ExecutionPlan skippedPlan = ExecutionPlan(
        userId: event.ownerId,
        farmId: event.farmId,
        requestText: 'Event: ${event.type.id}',
        intentResult: const IntentMatchResult(
          primaryIntent: AgriculturalIntent.unknown,
        ),
        selectedAgents: const <AgentDomain>[],
        steps: <ExecutionStep>[],
        status: ExecutionStatus.cancelled,
        completedAt: DateTime.now().toUtc(),
      );
      return OrchestrationResponse(
        plan: skippedPlan,
        summary: 'Duplicate event ignored (${event.effectiveDedupKey}).',
        agentResults: const <AgentResult>[],
        conflictNotes: const <ConflictResolutionNote>[],
        missingDataFields: const <String>[],
        isOfflineGenerated: isOffline,
        wasDuplicateEvent: true,
      );
    }

    final List<AgentDomain> domains =
        _eventProcessor.targetDomainsForEvent(event.type);

    final ExecutionPlan plan = planner.buildPlan(
      userId: event.ownerId,
      farmId: event.farmId,
      requestText: 'Event: ${event.type.id}',
      intentResult: IntentMatchResult(
        primaryIntent: domains.contains(AgentDomain.weatherAndWater)
            ? AgriculturalIntent.weatherRisk
            : AgriculturalIntent.dailyFarmingTasks,
        confidence: 1.0,
      ),
      selectedAgents: domains,
      includesTaskMutation: event.type == AgriculturalEventType.rainfallRisk ||
          event.type == AgriculturalEventType.diseaseSymptomsRecorded,
    );

    return _executePlan(
      plan: plan,
      userId: event.ownerId,
      activeRoleId: activeRoleId,
      isOffline: isOffline,
      farmId: event.farmId,
      localeCode: localeCode,
      triggerType: event.type.id,
      wantsTaskCreation: event.type == AgriculturalEventType.rainfallRisk ||
          event.type == AgriculturalEventType.diseaseSymptomsRecorded,
      eventPayload: event.payload,
    );
  }

  Future<OrchestrationResponse> _executePlan({
    required ExecutionPlan plan,
    required String userId,
    required String activeRoleId,
    required bool isOffline,
    required String? farmId,
    required String localeCode,
    required String triggerType,
    required bool wantsTaskCreation,
    Map<String, Object?> eventPayload = const <String, Object?>{},
  }) async {
    plan.status = ExecutionStatus.running;
    final List<AgentExecutionLog> logs = <AgentExecutionLog>[];
    final String activityId = UuidGenerator.v4();

    // Step 0: Retrieve personalized Digital Farm Context
    final DigitalFarmContextBundle contextBundle =
        await farmContextService.buildContext(
      userId: userId,
      activeRoleId: activeRoleId,
      isOffline: isOffline,
      farmId: farmId,
      localeCode: localeCode,
    );
    plan.steps.first.status = ExecutionStatus.completed;
    plan.steps.first.outputSummary =
        'Farm context loaded (${contextBundle.activeCrops.length} active crop(s), ${contextBundle.missingDataFields.length} missing field(s)).';

    logs.add(
      AgentExecutionLog(
        ownerId: userId,
        agentId: 'master_orchestrator',
        activityId: activityId,
        message: plan.steps.first.outputSummary!,
      ),
    );

    // Check weather cache availability honestly
    final ToolResult weatherToolResult = await toolExecutor.execute(
      toolName: 'read_cached_weather',
      ownerId: userId,
      args: <String, Object?>{'farmId': contextBundle.agentContext.farmId},
    );
    WeatherContext? resolvedWeather = contextBundle.agentContext.weatherContext;
    if (resolvedWeather == null &&
        weatherToolResult.success &&
        weatherToolResult.data is WeatherCache) {
      final WeatherCache wc = weatherToolResult.data! as WeatherCache;
      resolvedWeather = WeatherContext(
        locationKey: wc.locationKey,
        temperatureC: wc.temperatureC,
        humidityPct: wc.humidityPct,
        rainfallMm: wc.rainfallMm,
        fetchedAtUtc: wc.fetchedAt,
        isStale: wc.isStaleAt(DateTime.now().toUtc()),
        isDemoData: wc.isDemoData,
      );
    }

    // Sequential multi-agent coordination (sharing upstream results in metadata)
    final List<AgentResult> agentResults = <AgentResult>[];
    final Map<String, Object?> sharedMetadata = <String, Object?>{
      ...eventPayload,
      'primaryIntent': plan.intentResult.primaryIntent.id,
      'requestText': plan.requestText,
      'contextBundle': contextBundle,
      'missingDataFields': contextBundle.missingDataFields,
      'upstreamResults': <String, String>{},
    };

    for (final ExecutionStep step in plan.steps) {
      if (step.stepIndex == 0 ||
          step.toolName == 'create_farming_task' ||
          step.toolName == 'record_agent_activity') {
        continue;
      }
      final AgentDomain? domain = step.agentDomain;
      if (domain == null) continue;

      final AgentDescriptor? descriptor = agentRegistry.getByDomain(domain);
      if (descriptor == null || !descriptor.isAvailable) {
        step.status = ExecutionStatus.partiallyCompleted;
        step.outputSummary =
            '${descriptor?.name ?? domain.name} is registered in Phase 6 and awaiting full Phase 7 implementation.';
        logs.add(
          AgentExecutionLog(
            ownerId: userId,
            agentId: descriptor?.id ?? domain.name,
            activityId: activityId,
            logLevel: 'warn',
            message: step.outputSummary!,
          ),
        );
        continue;
      }

      if (isOffline && !descriptor.supportsOffline) {
        step.status = ExecutionStatus.failed;
        step.errorMessage =
            '${descriptor.name} requires online connectivity.';
        continue;
      }

      try {
        final AgentContext stepContext = AgentContext(
          requestId: plan.planId,
          activeRoleIds: contextBundle.agentContext.activeRoleIds,
          isOffline: isOffline,
          farmId: contextBundle.agentContext.farmId,
          localeCode: localeCode,
          farmContext: contextBundle.agentContext.farmContext,
          cropContext: contextBundle.agentContext.cropContext,
          weatherContext: resolvedWeather,
          financialContext: contextBundle.agentContext.financialContext,
          resourceContext: contextBundle.agentContext.resourceContext,
          metadata: Map<String, Object?>.unmodifiable(sharedMetadata),
        );

        final AgentResult result = await descriptor.implementation!
            .evaluate(stepContext)
            .timeout(stepTimeout);

        agentResults.add(result);
        (sharedMetadata['upstreamResults'] as Map<String, String>)[descriptor.id] =
            result.summary;
        step.status = ExecutionStatus.completed;
        step.outputSummary = result.summary;
        logs.add(
          AgentExecutionLog(
            ownerId: userId,
            agentId: descriptor.id,
            activityId: activityId,
            message: result.summary,
          ),
        );
      } catch (error) {
        step.status = ExecutionStatus.failed;
        step.errorMessage = error.toString();
        logs.add(
          AgentExecutionLog(
            ownerId: userId,
            agentId: descriptor.id,
            activityId: activityId,
            logLevel: 'error',
            message: 'Agent ${descriptor.name} failed.',
            errorDetails: error.toString(),
          ),
        );
      }
    }

    // Conflict resolution
    final List<ConflictResolutionNote> conflicts = conflictResolver.resolve(
      agentResults: agentResults,
      contextBundle: contextBundle,
      weatherStaleOrMissing: !weatherToolResult.success,
      marketDataStaleOrMissing: true,
    );

    // Propose real SQLite task if requested AND farm/crop context is sufficient
    AgentRecommendation? recommendation;
    AgentAction? pendingAction;
    String summary;

    final String? resolvedFarmId = contextBundle.agentContext.farmId;
    final CropRecord? activeCrop = contextBundle.activeCrops.isNotEmpty
        ? contextBundle.activeCrops.first
        : null;

    if (wantsTaskCreation && resolvedFarmId == null) {
      plan.status = ExecutionStatus.partiallyCompleted;
      summary =
          'Cannot schedule a farm task because no farm is registered in My Farm yet. Missing: ${contextBundle.missingDataFields.join(', ')}.';
    } else if (wantsTaskCreation && resolvedFarmId != null) {
      final String farmName =
          contextBundle.agentContext.farmContext?.farmName ?? 'Selected Farm';
      final String cropLabel = activeCrop != null
          ? '${activeCrop.cropName} (${activeCrop.growthStage})'
          : 'farm plots';
      final String taskTitle = activeCrop != null
          ? 'Inspect ${activeCrop.cropName} (${activeCrop.growthStage})'
          : 'General inspection on $farmName';
      final String taskDesc =
          'Proposed by Master AI Orchestrator for $cropLabel on $farmName. '
          '${agentResults.isNotEmpty ? agentResults.map((r) => r.summary).join(' ') : ''}';

      recommendation = AgentRecommendation(
        ownerId: userId,
        agentId: 'farm_operations',
        triggerType: triggerType,
        farmId: resolvedFarmId,
        cropRecordId: activeCrop?.id,
        title: 'Proposed Task: $taskTitle',
        recommendation: taskDesc.trim(),
        decisionSummary:
            'Intent: ${plan.intentResult.primaryIntent.id}; requires user approval before writing to Daily Farming Tasks.',
        confidenceScore: plan.intentResult.confidence,
        disclaimer:
            'Verify field conditions before acting. Automated scheduling requires your approval.',
        requiresUserApproval: true,
        status: 'awaiting_approval',
      );

      pendingAction = AgentAction(
        ownerId: userId,
        recommendationId: recommendation.id,
        agentId: 'farm_operations',
        actionType: 'create_farming_task',
        payloadJson: jsonEncode(<String, Object?>{
          'farmId': resolvedFarmId,
          'plotId': activeCrop?.plotId,
          'cropRecordId': activeCrop?.id,
          'title': taskTitle,
          'description': taskDesc.trim(),
          'category': 'crop_inspection',
          'priority': 'medium',
        }),
        requiresUserApproval: true,
        actionStatus: 'awaiting_approval',
      );

      for (final ExecutionStep s in plan.steps) {
        if (s.toolName == 'create_farming_task') {
          s.status = ExecutionStatus.awaitingApproval;
          s.outputSummary = 'Awaiting user approval for "$taskTitle".';
        }
      }
      plan.status = ExecutionStatus.awaitingApproval;
      summary =
          'Prepared task proposal "$taskTitle" for $farmName. Approve below to add it to Daily Farming Tasks.';
    } else if ((plan.intentResult.primaryIntent ==
                AgriculturalIntent.wasteUtilization ||
            eventPayload['proposeWasteListing'] == true) &&
        eventPayload['isContaminatedOrDiseased'] != true &&
        contextBundle.harvestHistory.any((h) => h.recoverableWasteKg > 0)) {
      final double totalRecKg = contextBundle.harvestHistory.fold<double>(
        0,
        (double s, HarvestRecord h) => s + h.recoverableWasteKg,
      );
      final String cropLabel = activeCrop?.cropName ?? 'Crop';
      final String listingTitle = '$cropLabel Recoverable Residue';

      recommendation = AgentRecommendation(
        ownerId: userId,
        agentId: 'resource_sustainability',
        triggerType: triggerType,
        farmId: resolvedFarmId,
        cropRecordId: activeCrop?.id,
        title: 'Proposed Waste-to-Wealth Listing: $listingTitle',
        recommendation: agentResults.map((AgentResult r) => r.summary).join('\n'),
        decisionSummary:
            'Prepared local Waste-to-Wealth listing (${totalRecKg.toStringAsFixed(1)} kg); requires user approval.',
        confidenceScore: plan.intentResult.confidence,
        disclaimer:
            'Saved locally as pending_sync when offline; never auto-published.',
        requiresUserApproval: true,
        status: 'awaiting_approval',
      );

      pendingAction = AgentAction(
        ownerId: userId,
        recommendationId: recommendation.id,
        agentId: 'resource_sustainability',
        actionType: 'create_waste_listing_draft',
        payloadJson: jsonEncode(<String, Object?>{
          'farmId': resolvedFarmId,
          'cropRecordId': activeCrop?.id,
          'title': listingTitle,
          'wasteType': 'crop_residues',
          'reusePathway': 'composting',
          'quantityKg': totalRecKg,
          'locationName': contextBundle.agentContext.farmContext?.locationName,
          'status': isOffline ? 'pending_sync' : 'draft',
        }),
        requiresUserApproval: true,
        actionStatus: 'awaiting_approval',
      );

      plan.status = ExecutionStatus.awaitingApproval;
      summary =
          '${agentResults.map((AgentResult r) => r.summary).join('\n')}\n\nPrepared Waste-to-Wealth listing "$listingTitle" (${totalRecKg.toStringAsFixed(1)} kg). Approve below to save it to the Waste Marketplace.';
    } else {
      plan.status = agentResults.isEmpty
          ? ExecutionStatus.partiallyCompleted
          : ExecutionStatus.completed;
      final String agentSummary = agentResults.isNotEmpty
          ? agentResults.map((AgentResult r) => r.summary).join('\n')
          : 'Intent "${plan.intentResult.primaryIntent.id}" routed to ${plan.selectedAgents.map((d) => d.name).join(', ')}. Full Phase 7 specialist reasoning is not yet connected; farm context (${contextBundle.activeCrops.length} active crop(s)) was retrieved.';
      summary = agentSummary;
    }

    for (final ExecutionStep s in plan.steps) {
      if (s.toolName == 'record_agent_activity') {
        s.status = ExecutionStatus.completed;
        s.outputSummary = 'Persisted orchestration audit trail.';
      }
    }
    plan.completedAt = DateTime.now().toUtc();

    final AgentActivity activity = AgentActivity(
      id: activityId,
      ownerId: userId,
      agentId: 'master_orchestrator',
      triggerType: triggerType,
      farmId: resolvedFarmId,
      cropRecordId: activeCrop?.id,
      recommendation: summary,
      decisionSummary:
          'Intent=${plan.intentResult.primaryIntent.id}; Agents=${plan.selectedAgents.map((d) => d.name).join(',')}; Conflicts=${conflicts.length}',
      actionStatus: plan.status.value,
      requiresUserApproval: pendingAction != null,
      isOfflineGenerated: isOffline,
    );

    await historyService.recordOrchestrationRun(
      activity: activity,
      recommendation: recommendation,
      pendingAction: pendingAction,
      logs: logs,
    );

    return OrchestrationResponse(
      plan: plan,
      summary: summary,
      agentResults: agentResults,
      conflictNotes: conflicts,
      missingDataFields: contextBundle.missingDataFields,
      isOfflineGenerated: isOffline,
      pendingAction: pendingAction,
      recommendation: recommendation,
      activity: activity,
    );
  }

  Future<OrchestrationResponse?> _handleViaLlama({
    required String userId,
    required String activeRoleId,
    required String requestText,
    required String? farmId,
    required String localeCode,
  }) async {
    await memory.hydrateFromRepository(userId, historyService.activityRepository);

    final DigitalFarmContextBundle bundle = await farmContextService.buildContext(
      userId: userId,
      activeRoleId: activeRoleId,
      isOffline: false,
      farmId: farmId,
      localeCode: localeCode,
    );

    final String? resolvedFarmId = bundle.agentContext.farmContext?.farmId ?? farmId;
    final Map<String, Object?> contextSummary = <String, Object?>{
      'farm_name': bundle.agentContext.farmContext?.farmName,
      'farm_location': bundle.agentContext.farmContext?.locationName,
      'soil_type': bundle.agentContext.farmContext?.soilType,
      'water_source': bundle.agentContext.farmContext?.primaryWaterSource,
      'active_crops': bundle.activeCrops
          .map(
            (CropRecord c) => <String, Object?>{
              'crop_name': c.cropName,
              'variety': c.variety,
              'sowing_date': c.sowingDate.toLocal().toIso8601String().split('T').first,
              'growth_stage': c.growthStage,
            },
          )
          .toList(),
      'pending_tasks_count': bundle.upcomingTasks.length,
    };

    final GoalPlanResult goalPlan = await llamaGateway!.planGoal(
      ownerId: userId,
      goalText: requestText,
      localeCode: localeCode,
      localDateIso: DateTime.now().toLocal().toIso8601String().split('T').first,
      farmContextSummary: contextSummary,
      farmerMemory: memory.factsFor(userId),
      history: memory.historyFor(userId),
    );

    if (!goalPlan.isGeneralQuestion &&
        goalPlan.steps.isEmpty &&
        goalPlan.navigation == null &&
        (goalPlan.directAnswer == null || goalPlan.directAnswer!.trim().isEmpty)) {
      return null;
    }

    AgentDomain domainFromAgentId(String agentId) {
      switch (agentId) {
        case 'crop_intelligence':
          return AgentDomain.cropIntelligence;
        case 'weather_water':
        case 'weather_and_water':
          return AgentDomain.weatherAndWater;
        case 'market_trade':
        case 'market_and_trade':
          return AgentDomain.marketAndTrade;
        case 'finance_risk':
        case 'finance_and_risk':
          return AgentDomain.financeAndRisk;
        case 'resource_sustainability':
        case 'resource_and_sustainability':
          return AgentDomain.resourceAndSustainability;
        case 'farm_operations':
        default:
          return AgentDomain.farmOperations;
      }
    }

    final List<AgentDomain> plannedDomains = goalPlan.steps
        .map((GoalStepProposal s) => domainFromAgentId(s.agentId))
        .toSet()
        .toList();

    final ExecutionPlan plan = ExecutionPlan(
      userId: userId,
      farmId: resolvedFarmId,
      requestText: requestText,
      intentResult: const IntentMatchResult(
        primaryIntent: AgriculturalIntent.dailyFarmingTasks,
        confidence: 0.9,
        isDeterministic: false,
      ),
      selectedAgents: plannedDomains,
      steps: goalPlan.steps
          .asMap()
          .entries
          .map(
            (MapEntry<int, GoalStepProposal> entry) => ExecutionStep(
              stepIndex: entry.key,
              title: entry.value.objective,
              agentDomain: domainFromAgentId(entry.value.agentId),
              toolName: entry.value.toolName,
              requiresApproval: entry.value.requiresConfirmation,
            ),
          )
          .toList(),
      status: ExecutionStatus.running,
    );

    // 1. General agricultural Q&A without forcing unnecessary app tools
    if (goalPlan.isGeneralQuestion &&
        goalPlan.directAnswer != null &&
        goalPlan.directAnswer!.trim().isNotEmpty &&
        goalPlan.steps.isEmpty) {
      final String answer = goalPlan.directAnswer!.trim();
      plan.status = ExecutionStatus.completed;
      plan.completedAt = DateTime.now().toUtc();
      memory.recordTurn(ownerId: userId, role: 'user', content: requestText);
      memory.recordTurn(ownerId: userId, role: 'assistant', content: answer);
      return OrchestrationResponse(
        plan: plan,
        summary: answer,
        agentResults: const <AgentResult>[],
        conflictNotes: const <ConflictResolutionNote>[],
        missingDataFields: goalPlan.missingInfo,
        isOfflineGenerated: false,
        usedLlama: true,
      );
    }

    // 2. Allowlisted AI Navigation
    if (goalPlan.navigation != null &&
        AiNavigationService.isAllowed(goalPlan.navigation!.routeId)) {
      final String navId = goalPlan.navigation!.routeId;
      final String reply = goalPlan.directAnswer ??
          'Opening ${navId.replaceAll('_', ' ')} for you.';
      plan.status = ExecutionStatus.completed;
      plan.completedAt = DateTime.now().toUtc();
      memory.recordTurn(ownerId: userId, role: 'user', content: requestText);
      memory.recordTurn(ownerId: userId, role: 'assistant', content: reply);
      return OrchestrationResponse(
        plan: plan,
        summary: reply,
        agentResults: const <AgentResult>[],
        conflictNotes: const <ConflictResolutionNote>[],
        missingDataFields: bundle.missingDataFields,
        isOfflineGenerated: false,
        requestedNavigationRoute: navId,
        requestedNavigationParams: goalPlan.navigation!.params,
        usedLlama: true,
      );
    }

    // 3. Multi-step dependent goal execution with dynamic agent delegation & bounded 1x replanning
    final List<Map<String, Object?>> toolOutputs = <Map<String, Object?>>[];
    final List<AgentResult> agentResults = <AgentResult>[];
    final Set<String> completedStepIds = <String>{};
    AgentRecommendation? recommendation;
    AgentAction? pendingAction;
    final String activityId = UuidGenerator.v4();
    bool replannedOnce = false;

    List<GoalStepProposal> queue = List<GoalStepProposal>.from(goalPlan.steps);
    int safetyCounter = 0;

    while (queue.isNotEmpty && safetyCounter < 8) {
      safetyCounter++;
      final int readyIdx = queue.indexWhere(
        (GoalStepProposal s) =>
            s.dependsOn.every((String dep) => completedStepIds.contains(dep)),
      );
      if (readyIdx == -1) {
        // Remaining steps have unmet/failed dependencies; stop safely instead of running out-of-order.
        break;
      }
      final GoalStepProposal step = queue.removeAt(readyIdx);

      // Dynamic delegation to specialized agent when step is reasoning/analysis (toolName == null).
      if (step.toolName == null || step.toolName!.isEmpty) {
        final AgentDomain domain = domainFromAgentId(step.agentId);
        final KrishivedaAgent? specialized =
            agentRegistry.getByDomain(domain)?.implementation;
        if (specialized != null) {
          final AgentResult agentRes = await specialized.evaluate(bundle.agentContext);
          agentResults.add(agentRes);
          toolOutputs.add(<String, Object?>{
            'step_id': step.stepId,
            'agent_id': step.agentId,
            'tool_name': 'agent_reasoning:${domain.name}',
            'success': true,
            'message': agentRes.summary,
            'data': <String, Object?>{
              'contributing_factors': agentRes.contributingFactors,
              'confidence_score': agentRes.confidenceScore,
            },
          });
        }
        completedStepIds.add(step.stepId);
        continue;
      }

      final AgentTool? registeredTool = toolExecutor.registry.find(step.toolName!);
      final bool isConsequential = step.requiresConfirmation ||
          (registeredTool != null &&
              registeredTool.riskLevel == ToolRiskLevel.consequential);

      if (isConsequential) {
        final String actionTitle =
            (step.args['title'] as String?) ?? step.objective;
        final Map<String, Object?> actionPayload = <String, Object?>{
          'farmId': resolvedFarmId,
          ...step.args,
          if (step.toolName == 'create_farming_task' &&
              !step.args.containsKey('dueAt'))
            'dueAt': (step.args['due_date_iso'] as String?) ??
                DateTime.now().add(const Duration(days: 1)).toUtc().toIso8601String(),
          if (step.toolName == 'create_farming_task' &&
              !step.args.containsKey('title'))
            'title': actionTitle,
        };
        recommendation = AgentRecommendation(
          ownerId: userId,
          agentId: step.agentId,
          triggerType: 'voice_goal',
          farmId: resolvedFarmId,
          title: 'Confirmation Required: $actionTitle',
          recommendation: step.objective,
          decisionSummary:
              'User confirmation required before executing ${step.toolName}.',
        );
        pendingAction = AgentAction(
          ownerId: userId,
          recommendationId: recommendation.id,
          agentId: step.agentId,
          actionType: step.toolName!,
          payloadJson: jsonEncode(actionPayload),
          requiresUserApproval: true,
          actionStatus: 'awaiting_approval',
        );
        plan.status = ExecutionStatus.awaitingApproval;
        break;
      }

      final ToolResult res = await toolExecutor.execute(
        toolName: step.toolName!,
        ownerId: userId,
        args: step.args,
      );

      if (!res.success && !replannedOnce) {
        replannedOnce = true;
        final GoalPlanResult recovery = await llamaGateway!.replanGoal(
          ownerId: userId,
          goalText: requestText,
          failedStepId: step.stepId,
          failedTool: step.toolName,
          errorMessage: res.errorMessage ?? 'Tool failed',
          completedResults: toolOutputs,
          localeCode: localeCode,
        );
        if (recovery.steps.isNotEmpty) {
          queue = List<GoalStepProposal>.from(recovery.steps);
          continue;
        }
      }

      if (res.success) {
        completedStepIds.add(step.stepId);
      }
      toolOutputs.add(<String, Object?>{
        'step_id': step.stepId,
        'agent_id': step.agentId,
        'tool_name': res.toolName,
        'success': res.success,
        'message': res.message ?? res.errorMessage,
        'data': res.data,
      });
    }

    final List<ConflictResolutionNote> conflicts = conflictResolver.resolve(
      agentResults: agentResults,
      contextBundle: bundle,
    );

    final String reply;
    if (pendingAction != null) {
      reply =
          'I prepared "${recommendation?.title ?? pendingAction.actionType}". Please confirm to proceed.';
    } else if (toolOutputs.isEmpty && goalPlan.directAnswer != null) {
      reply = goalPlan.directAnswer!;
    } else {
      reply = await llamaGateway!.synthesize(
        ownerId: userId,
        userMessage: requestText,
        localeCode: localeCode,
        intent: goalPlan.objectiveSummary,
        toolResults: toolOutputs,
        history: memory.historyFor(userId),
      );
    }

    plan.status = pendingAction != null
        ? ExecutionStatus.awaitingApproval
        : ExecutionStatus.completed;
    plan.completedAt = DateTime.now().toUtc();

    final AgentActivity activity = AgentActivity(
      id: activityId,
      ownerId: userId,
      agentId: 'master_orchestrator',
      triggerType: 'voice_goal',
      farmId: resolvedFarmId,
      recommendation: reply,
      decisionSummary:
          'Goal=${goalPlan.objectiveSummary}; Agents=${plannedDomains.map((d) => d.name).join(',')}; Steps=${completedStepIds.length}',
      actionStatus: plan.status.value,
      requiresUserApproval: pendingAction != null,
      isOfflineGenerated: false,
    );

    await historyService.recordOrchestrationRun(
      activity: activity,
      recommendation: recommendation,
      pendingAction: pendingAction,
      logs: const <AgentExecutionLog>[],
    );

    memory.recordTurn(ownerId: userId, role: 'user', content: requestText);
    memory.recordTurn(ownerId: userId, role: 'assistant', content: reply);
    if (goalPlan.objectiveSummary.isNotEmpty) {
      memory.saveFarmerFact(userId, 'Goal: ${goalPlan.objectiveSummary}');
    }

    return OrchestrationResponse(
      plan: plan,
      summary: reply,
      agentResults: agentResults,
      conflictNotes: conflicts,
      missingDataFields: <String>{
        ...bundle.missingDataFields,
        ...goalPlan.missingInfo,
      }.toList(),
      isOfflineGenerated: false,
      pendingAction: pendingAction,
      recommendation: recommendation,
      activity: activity,
      usedLlama: true,
    );
  }

  String? _buildLocalizedOfflineFallback({
    required String requestText,
    required String localeCode,
    required DigitalFarmContextBundle bundle,
    required bool llamaUnavailable,
  }) {
    final String q = requestText.trim().toLowerCase();
    final bool isGreeting = RegExp(
      r'^(hi|hello|hey|namaste|namaskar|good\s+(morning|afternoon|evening)|hlo|kaise\s+ho|kasa\s+ahes|नमस्ते|नमस्कार|हॅलो|हेलो)\b',
    ).hasMatch(q) || q.contains('who are you') || q.contains('what can you do') || q.contains('help');

    final String farmName = bundle.agentContext.farmContext?.farmName ?? '';
    final String cropNames =
        bundle.activeCrops.map((CropRecord c) => c.cropName).take(3).join(', ');
    final String contextNote = cropNames.isNotEmpty
        ? ' ($farmName: $cropNames)'
        : (farmName.isNotEmpty ? ' ($farmName)' : '');

    final String modePrefix = llamaUnavailable
        ? (localeCode == 'hi'
            ? '[ऑफ़लाइन/स्थानीय सहायक — Llama सर्वर अनुपलब्ध] '
            : localeCode == 'mr'
                ? '[ऑफलाइन/स्थानिक सहाय्यक — Llama सर्व्हर उपलब्ध नाही] '
                : '[Local Fallback — Llama AI server unreachable] ')
        : (localeCode == 'hi'
            ? '[ऑफ़लाइन सहायक] '
            : localeCode == 'mr'
                ? '[ऑफलाइन सहाय्यक] '
                : '[Offline Assistant] ');

    if (isGreeting) {
      if (localeCode == 'hi') {
        return '$modePrefixनमस्ते! मैं कृषी AI हूँ$contextNote। आप मुझसे अपनी फसल, सिंचाई, मौसम, मंडी भाव, फसल रोग या कृषि अपशिष्ट से कमाई के बारे में पूछ सकते हैं।';
      }
      if (localeCode == 'mr') {
        return '$modePrefixनमस्कार! मी कृषी AI आहे$contextNote. तुम्ही मला तुमची पिके, सिंचन, हवामान, बाजारभाव, पीक रोग किंवा कृषी कचऱ्यापासून उत्पन्न याबद्दल विचारू शकता.';
      }
      return '${modePrefix}Hello! I am KRISHI AI$contextNote. Ask me about your crops, irrigation, weather, mandi prices, crop disease, or turning farm waste into value.';
    }

    // Basic FAQ fallback when Llama is unreachable so farmers get honest guidance.
    if (localeCode == 'hi') {
      return '$modePrefixमैं अभी केवल स्थानीय कृषि नियमों से उत्तर दे सकता हूँ$contextNote। कृपया फसल, सिंचाई, मौसम, मंडी भाव, सरकारी योजना, या खर्च के बारे में स्पष्ट पूछें।';
    }
    if (localeCode == 'mr') {
      return '$modePrefixसध्या मी फक्त स्थानिक कृषी नियमांमधून मदत करू शकतो$contextNote. कृपया पिके, सिंचन, हवामान, बाजारभाव, योजना किंवा खर्चाबद्दल स्पष्ट विचारा.';
    }
    return '${modePrefix}I could not reach the Llama AI server$contextNote. Offline, I can still help with your farm tasks, crop records, irrigation checks, expenses, or waste listings—try asking specifically about one of those.';
  }
}
