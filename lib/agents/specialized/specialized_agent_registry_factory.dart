import '../../data/repositories/sqlite_marketplace_repository.dart';
import '../base/agent_interface.dart';
import '../orchestrator/agent_registry.dart';
import 'crop_intelligence_agent.dart';
import 'farm_operations_agent.dart';
import 'finance_risk_agent.dart';
import 'market_trade_agent.dart';
import 'resource_sustainability_agent.dart';
import 'weather_water_agent.dart';

/// Creates an [AgentRegistry] populated with all six Phase 7 specialized
/// rule-based agents (`isImplemented: true`).
AgentRegistry createPopulatedAgentRegistry({
  SqliteMarketplaceRepository? marketplaceRepository,
  WeatherDataProvider? weatherDataProvider,
}) {
  final CropIntelligenceAgent cropAgent = CropIntelligenceAgent();
  final WeatherWaterAgent weatherAgent = WeatherWaterAgent(
    liveWeatherProvider: weatherDataProvider,
  );
  final MarketTradeAgent marketAgent = MarketTradeAgent(
    marketplaceRepository: marketplaceRepository,
  );
  final FinanceRiskAgent financeAgent = FinanceRiskAgent();
  final ResourceSustainabilityAgent resourceAgent = ResourceSustainabilityAgent();
  final FarmOperationsAgent opsAgent = FarmOperationsAgent();

  final AgentRegistry registry = AgentRegistry();
  registry.register(
    AgentDescriptor(
      id: cropAgent.agentId,
      domain: AgentDomain.cropIntelligence,
      name: cropAgent.agentName,
      supportedCapabilities: cropAgent.supportedCapabilities,
      requiredContext: cropAgent.requiredContext,
      requiredTools: cropAgent.availableTools,
      supportsOffline: cropAgent.supportsOfflineExecution,
      isImplemented: true,
      implementation: cropAgent,
    ),
  );
  registry.register(
    AgentDescriptor(
      id: weatherAgent.agentId,
      domain: AgentDomain.weatherAndWater,
      name: weatherAgent.agentName,
      supportedCapabilities: weatherAgent.supportedCapabilities,
      requiredContext: weatherAgent.requiredContext,
      requiredTools: weatherAgent.availableTools,
      supportsOffline: weatherAgent.supportsOfflineExecution,
      isImplemented: true,
      implementation: weatherAgent,
    ),
  );
  registry.register(
    AgentDescriptor(
      id: marketAgent.agentId,
      domain: AgentDomain.marketAndTrade,
      name: marketAgent.agentName,
      supportedCapabilities: marketAgent.supportedCapabilities,
      requiredContext: marketAgent.requiredContext,
      requiredTools: marketAgent.availableTools,
      supportsOffline: marketAgent.supportsOfflineExecution,
      isImplemented: true,
      implementation: marketAgent,
    ),
  );
  registry.register(
    AgentDescriptor(
      id: financeAgent.agentId,
      domain: AgentDomain.financeAndRisk,
      name: financeAgent.agentName,
      supportedCapabilities: financeAgent.supportedCapabilities,
      requiredContext: financeAgent.requiredContext,
      requiredTools: financeAgent.availableTools,
      supportsOffline: financeAgent.supportsOfflineExecution,
      isImplemented: true,
      implementation: financeAgent,
    ),
  );
  registry.register(
    AgentDescriptor(
      id: resourceAgent.agentId,
      domain: AgentDomain.resourceAndSustainability,
      name: resourceAgent.agentName,
      supportedCapabilities: resourceAgent.supportedCapabilities,
      requiredContext: resourceAgent.requiredContext,
      requiredTools: resourceAgent.availableTools,
      supportsOffline: resourceAgent.supportsOfflineExecution,
      isImplemented: true,
      implementation: resourceAgent,
    ),
  );
  registry.register(
    AgentDescriptor(
      id: opsAgent.agentId,
      domain: AgentDomain.farmOperations,
      name: opsAgent.agentName,
      supportedCapabilities: opsAgent.supportedCapabilities,
      requiredContext: opsAgent.requiredContext,
      requiredTools: opsAgent.availableTools,
      supportsOffline: opsAgent.supportsOfflineExecution,
      isImplemented: true,
      implementation: opsAgent,
    ),
  );
  return registry;
}
