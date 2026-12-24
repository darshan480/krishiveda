import '../../data/models/task_model.dart';
import '../base/agent_interface.dart';
import '../contracts/agent_contexts.dart';
import '../services/farm_context_service.dart';
import 'specialized_agent_base.dart';

/// Agent 6: Farm Operations Agent (prioritized daily tasks & deduplication).
class FarmOperationsAgent extends SpecializedKrishivedaAgent {
  @override
  String get agentId => 'farm_operations';
  @override
  String get agentName => 'Farm Operations Agent';
  @override
  AgentDomain get domain => AgentDomain.farmOperations;
  @override
  bool get supportsOfflineExecution => true;

  @override
  List<String> get supportedIntents => const <String>[
        'daily_farming_tasks',
        'task_scheduling',
      ];

  @override
  List<String> get supportedCapabilities => const <String>[
        'daily_farming_tasks',
        'task_scheduling',
        'inspection_planning',
      ];

  @override
  List<String> get requiredContext =>
      const <String>['farmContext', 'cropContext'];

  @override
  List<String> get availableTools => const <String>[
        'read_farming_tasks',
        'create_farming_task',
        'update_farming_task',
        'create_notification_event',
      ];

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    final DigitalFarmContextBundle? bundle =
        context.metadata['contextBundle'] as DigitalFarmContextBundle?;
    final FarmContext? farm = context.farmContext;
    final CropContext? crop = context.cropContext;
    final Map<String, String> upstream =
        (context.metadata['upstreamResults'] as Map<String, String>?) ??
            <String, String>{};

    final List<String> missing = <String>[
      if (farm == null) 'farm_profile',
    ];
    final List<String> evidence = <String>[];
    final List<String> risks = <String>[];
    final List<String> proposedActions = <String>[];

    final List<FarmingTask> existingTasks =
        bundle?.upcomingTasks ?? const <FarmingTask>[];
    final DateTime now = DateTime.now().toUtc();
    final List<FarmingTask> overdue = existingTasks
        .where((FarmingTask t) => t.dueAt.isBefore(now))
        .toList();

    evidence.add('Open tasks: ${existingTasks.length} (${overdue.length} overdue)');
    if (crop != null) {
      evidence.add('Active crop: ${crop.cropName} (${crop.growthStage})');
    }

    if (overdue.isNotEmpty) {
      risks.add('${overdue.length} overdue task(s) require immediate attention.');
    }

    final String desiredTitle = crop != null
        ? 'Inspect ${crop.cropName} (${crop.growthStage})'
        : 'General inspection on ${farm?.farmName ?? 'Farm'}';
    final bool duplicateExists = existingTasks.any(
      (FarmingTask t) =>
          t.title.toLowerCase() == desiredTitle.toLowerCase(),
    );

    if (duplicateExists) {
      proposedActions.add(
        'Skipped duplicate task "$desiredTitle" (already pending in Daily Farming Tasks).',
      );
    } else if (farm != null) {
      proposedActions.add(
        'Propose creating "$desiredTitle" (awaiting user approval).',
      );
    }

    final String weatherUpstream = upstream['weather_water'] ?? '';
    final StringBuffer summary = StringBuffer()
      ..writeln('Farm Operations Plan (${farm?.farmName ?? 'No farm'}):');
    if (overdue.isNotEmpty) {
      summary.writeln(
        '1. [URGENT] Complete or reschedule ${overdue.length} overdue task(s): ${overdue.map((t) => t.title).take(2).join(', ')}.',
      );
    }
    if (weatherUpstream.toLowerCase().contains('postpone irrigation')) {
      summary.writeln(
        '2. [WEATHER SYNC] Weather & Water Agent recommends postponing irrigation; focus on drainage/field inspection.',
      );
    }
    if (crop != null) {
      summary.writeln(
        '• Crop inspection for ${crop.cropName} (${crop.growthStage})${duplicateExists ? ' [already scheduled]' : ' [proposed for approval]'}.',
      );
      if (crop.expectedHarvestDateUtc != null &&
          crop.expectedHarvestDateUtc!.difference(now).inDays <= 14) {
        summary.writeln(
          '• Harvest preparation: expected harvest within 14 days.',
        );
      }
    }

    return SpecializedAgentReport(
      agentId: agentId,
      agentName: agentName,
      domain: domain,
      supportedIntents: supportedIntents,
      supportedCapabilities: supportedCapabilities,
      requiredContext: requiredContext,
      availableTools: availableTools,
      supportsOffline: supportsOfflineExecution,
      summary: summary.toString().trim(),
      evidenceSummary: evidence,
      missingInformation: missing,
      dataFreshness: 'Local SQLite tasks & crop records',
      riskIndicators: risks,
      proposedActions: proposedActions,
      requiresUserApproval: !duplicateExists && farm != null,
      isOfflineGenerated: context.isOffline,
      disclaimer:
          'Task scheduling is triggered on request; continuous background monitoring requires WorkManager scheduling.',
    ).toAgentResult();
  }
}
