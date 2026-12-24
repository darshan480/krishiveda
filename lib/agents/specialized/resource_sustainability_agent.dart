import '../../data/models/crop_model.dart';
import '../base/agent_interface.dart';
import '../contracts/agent_contexts.dart';
import '../knowledge/agricultural_rules.dart';
import '../services/farm_context_service.dart';
import 'specialized_agent_base.dart';

/// Optional Waste-to-Wealth marketplace & equipment sharing integration hook.
abstract interface class WasteMarketplaceGateway {
  Future<List<String>> findMatchingRecyclers({
    required String wasteCategory,
    required String locationName,
  });
}

/// Agent 5: Resource & Sustainability Agent (Waste-to-Wealth, equipment, metrics).
class ResourceSustainabilityAgent extends SpecializedKrishivedaAgent {
  ResourceSustainabilityAgent({this.wasteMarketplaceGateway});

  final WasteMarketplaceGateway? wasteMarketplaceGateway;

  @override
  String get agentId => 'resource_sustainability';
  @override
  String get agentName => 'Resource & Sustainability Agent';
  @override
  AgentDomain get domain => AgentDomain.resourceAndSustainability;
  @override
  bool get supportsOfflineExecution => true;

  @override
  List<String> get supportedIntents => const <String>[
        'waste_utilization',
        'equipment_assistance',
      ];

  @override
  List<String> get supportedCapabilities => supportedIntents;

  @override
  List<String> get requiredContext =>
      const <String>['resourceContext', 'farmContext'];

  @override
  List<String> get availableTools =>
      const <String>['read_farm_info', 'read_crop_records'];

  @override
  Future<AgentResult> evaluate(AgentContext context) async {
    final String intent =
        (context.metadata['primaryIntent'] as String?) ?? 'waste_utilization';
    final DigitalFarmContextBundle? bundle =
        context.metadata['contextBundle'] as DigitalFarmContextBundle?;
    final ResourceContext? res = context.resourceContext;

    final List<String> missing = <String>[];
    final List<String> evidence = <String>[];
    final List<String> risks = <String>[];
    final List<String> actions = <String>[];

    if (intent == 'equipment_assistance') {
      final List<String> eq = res?.availableEquipment ?? const <String>[];
      if (eq.isEmpty) {
        missing.add('equipment_listings_repository');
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
        summary: eq.isEmpty
            ? 'Equipment sharing & rental matching awaits Gauri\'s Equipment Marketplace repository. No equipment records are available locally yet.'
            : 'Matched local equipment options: ${eq.join(', ')}.',
        evidenceSummary: evidence,
        missingInformation: missing,
        dataFreshness: 'Local resource snapshot',
        riskIndicators: risks,
        proposedActions: actions,
        requiresUserApproval: false,
        isOfflineGenerated: context.isOffline,
      ).toAgentResult();
    }

    // Waste-to-Wealth evaluation
    final bool? isContaminated =
        context.metadata['isContaminatedOrDiseased'] as bool?;
    final String wasteCategory =
        (context.metadata['wasteCategory'] as String?) ?? 'crop_residue';
    final double? unitPriceInrPerKg =
        (context.metadata['unitPriceInrPerKg'] as num?)?.toDouble();

    final double recordedRecoverableKg = bundle == null
        ? (res?.estimatedWasteKg ?? 0)
        : bundle.harvestHistory.fold<double>(
            0,
            (double sum, HarvestRecord h) => sum + h.recoverableWasteKg,
          );
    final double recordedUnusableKg = bundle == null
        ? 0
        : bundle.harvestHistory.fold<double>(
            0,
            (double sum, HarvestRecord h) => sum + h.unusableWasteKg,
          );

    evidence.add(
      'Recorded recoverable waste: ${recordedRecoverableKg.toStringAsFixed(1)} kg',
    );
    if (recordedUnusableKg > 0) {
      evidence.add(
        'Recorded unusable waste: ${recordedUnusableKg.toStringAsFixed(1)} kg',
      );
    }

    if (isContaminated == true) {
      risks.add('Contaminated or diseased agricultural waste flagged.');
      return SpecializedAgentReport(
        agentId: agentId,
        agentName: agentName,
        domain: domain,
        supportedIntents: supportedIntents,
        supportedCapabilities: supportedCapabilities,
        requiredContext: requiredContext,
        availableTools: availableTools,
        supportsOffline: supportsOfflineExecution,
        summary:
            'SAFETY BLOCK: Contaminated or diseased waste must NOT be reused for animal feed, food, or raw field mulching. Route only to controlled thermal disposal or verified industrial treatment.',
        evidenceSummary: evidence,
        missingInformation: missing,
        dataFreshness: 'Local harvest & waste records',
        riskIndicators: risks,
        proposedActions: const <String>[
          'Isolate contaminated waste away from healthy plots and livestock.',
        ],
        requiresUserApproval: false,
        isOfflineGenerated: context.isOffline,
      ).toAgentResult();
    }

    if (isContaminated == null) {
      missing.add('contamination_status');
    }

    final WasteUtilizationRule rule = AgriculturalKnowledgeBase.wasteRules
        .firstWhere(
      (WasteUtilizationRule r) => r.wasteCategory == wasteCategory,
      orElse: () => AgriculturalKnowledgeBase.wasteRules.first,
    );

    final StringBuffer sb = StringBuffer()
      ..writeln(
        'Waste-to-Wealth pathways (${recordedRecoverableKg.toStringAsFixed(1)} kg recoverable recorded):',
      );
    for (final String pathway in rule.safePathways) {
      sb.writeln('• $pathway');
    }
    if (isContaminated == null) {
      sb.writeln(
        'Note: Confirm the waste is free of pesticide/disease contamination before composting, animal bedding, or resale.',
      );
    }
    if (unitPriceInrPerKg != null && recordedRecoverableKg > 0) {
      final double grossRevenue = unitPriceInrPerKg * recordedRecoverableKg;
      sb.writeln(
        'Estimated gross revenue (before transport/processing costs, NOT net profit): ₹${grossRevenue.toStringAsFixed(2)} at ₹${unitPriceInrPerKg.toStringAsFixed(2)}/kg.',
      );
    } else {
      missing.add('waste_unit_price');
    }

    if (recordedRecoverableKg > 0) {
      actions.add(
        'Prepare a Waste-to-Wealth listing (requires explicit user approval and Gauri\'s marketplace module).',
      );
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
      summary: sb.toString().trim(),
      evidenceSummary: evidence,
      missingInformation: missing,
      dataFreshness: 'Local harvest records (no fabricated CO2 or price claims)',
      riskIndicators: risks,
      proposedActions: actions,
      requiresUserApproval: false,
      isOfflineGenerated: context.isOffline,
      disclaimer: rule.safetyNote,
    ).toAgentResult();
  }
}
