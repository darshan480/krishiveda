import '../base/agent_interface.dart';

/// Structured diagnostic metadata attached to [AgentResult.contributingFactors]
/// and [AgentContext.metadata] by all 6 specialized agents.
class SpecializedAgentReport {
  const SpecializedAgentReport({
    required this.agentId,
    required this.agentName,
    required this.domain,
    required this.supportedIntents,
    required this.supportedCapabilities,
    required this.requiredContext,
    required this.availableTools,
    required this.supportsOffline,
    required this.summary,
    required this.evidenceSummary,
    required this.missingInformation,
    required this.dataFreshness,
    required this.riskIndicators,
    required this.proposedActions,
    required this.requiresUserApproval,
    required this.isOfflineGenerated,
    this.disclaimer,
  });

  final String agentId;
  final String agentName;
  final AgentDomain domain;
  final List<String> supportedIntents;
  final List<String> supportedCapabilities;
  final List<String> requiredContext;
  final List<String> availableTools;
  final bool supportsOffline;
  final String summary;
  final List<String> evidenceSummary;
  final List<String> missingInformation;
  final String dataFreshness;
  final List<String> riskIndicators;
  final List<String> proposedActions;
  final bool requiresUserApproval;
  final bool isOfflineGenerated;
  final String? disclaimer;

  AgentResult toAgentResult() {
    final List<String> factors = <String>[
      ...evidenceSummary,
      if (missingInformation.isNotEmpty)
        'Missing data: ${missingInformation.join(', ')}',
      'Data freshness: $dataFreshness',
      if (riskIndicators.isNotEmpty) 'Risks: ${riskIndicators.join('; ')}',
      if (proposedActions.isNotEmpty)
        'Proposed actions: ${proposedActions.join('; ')}',
    ];

    return AgentResult(
      domain: domain,
      summary: summary,
      requiresUserApproval: requiresUserApproval,
      isOfflineGenerated: isOfflineGenerated,
      confidenceScore: missingInformation.isEmpty ? 0.85 : 0.65,
      contributingFactors: factors,
      disclaimer: disclaimer,
    );
  }
}

/// Base contract for Phase 7 specialized agents providing metadata + execution.
abstract class SpecializedKrishivedaAgent implements KrishivedaAgent {
  String get agentId;
  String get agentName;
  List<String> get supportedIntents;
  List<String> get supportedCapabilities;
  List<String> get requiredContext;
  List<String> get availableTools;
}
