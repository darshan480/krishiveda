import '../contracts/agent_contexts.dart';

/// Identifiers for the Master AI Orchestrator and six specialized agents.
enum AgentDomain {
  orchestrator,
  cropIntelligence,
  weatherAndWater,
  marketAndTrade,
  financeAndRisk,
  resourceAndSustainability,
  farmOperations,
}

/// Standardized input context shared across collaborative KRISHIVEDA agents.
class AgentContext {
  const AgentContext({
    required this.requestId,
    required this.activeRoleIds,
    required this.isOffline,
    this.farmId,
    this.localeCode = 'en',
    this.farmContext,
    this.cropContext,
    this.weatherContext,
    this.financialContext,
    this.resourceContext,
    this.metadata = const <String, Object?>{},
  });

  final String requestId;
  final List<String> activeRoleIds;
  final bool isOffline;
  final String? farmId;
  final String localeCode;
  final FarmContext? farmContext;
  final CropContext? cropContext;
  final WeatherContext? weatherContext;
  final FinancialContext? financialContext;
  final ResourceContext? resourceContext;
  final Map<String, Object?> metadata;
}

/// Standardized response envelope ensuring explainability, offline awareness,
/// and explicit user confirmation for consequential actions.
class AgentResult {
  const AgentResult({
    required this.domain,
    required this.summary,
    required this.requiresUserApproval,
    required this.isOfflineGenerated,
    this.confidenceScore,
    this.contributingFactors = const <String>[],
    this.disclaimer,
  });

  final AgentDomain domain;
  final String summary;
  final bool requiresUserApproval;
  final bool isOfflineGenerated;
  final double? confidenceScore;
  final List<String> contributingFactors;
  final String? disclaimer;
}

/// Common interface implemented by all autonomous agents in KRISHIVEDA.
abstract interface class KrishivedaAgent {
  /// Specialized domain owned by this agent.
  AgentDomain get domain;

  /// Whether this agent can execute core reasoning while the device is offline.
  bool get supportsOfflineExecution;

  /// Evaluates shared farm context and returns an explainable recommendation.
  Future<AgentResult> evaluate(AgentContext context);
}
