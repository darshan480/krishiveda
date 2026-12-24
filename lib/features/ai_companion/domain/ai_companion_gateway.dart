import '../../../agents/base/agent_interface.dart';

/// Integration gateway for Archana's Master AI Orchestrator & 6 specialized
/// agents.
///
/// UI components in `KrishiAiTab` depend only on this interface. When no
/// orchestrator implementation is registered yet, [isConnected] is false and
/// the UI reports that honestly without fabricating AI responses.
abstract interface class AiCompanionGateway {
  bool get isConnected;

  Future<AgentResult> sendQuery({
    required String query,
    required AgentContext context,
  });
}

/// Default Phase 4 stub indicating the AI orchestrator is awaiting integration.
class UnconnectedAiCompanionGateway implements AiCompanionGateway {
  const UnconnectedAiCompanionGateway();

  @override
  bool get isConnected => false;

  @override
  Future<AgentResult> sendQuery({
    required String query,
    required AgentContext context,
  }) {
    throw StateError(
      'AI Orchestrator is not connected yet. Integration owned by Archana.',
    );
  }
}
