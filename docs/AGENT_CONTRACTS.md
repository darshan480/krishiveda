# KRISHIVEDA — Agent Contracts (Phase 6)

**Location:** `lib/agents/base/agent_interface.dart`, `lib/agents/contracts/agent_contexts.dart`, `lib/agents/orchestrator/agent_registry.dart`

## 1. `KrishivedaAgent` Interface
Each specialized agent implements:
- `AgentDomain get domain`
- `bool get supportsOfflineExecution`
- `Future<AgentResult> evaluate(AgentContext context)`

## 2. `AgentContext` & `AgentResult`
- `AgentContext` carries `requestId`, `activeRoleIds`, `isOffline`, `farmId`, `localeCode`, `FarmContext`, `CropContext`, `WeatherContext`, `FinancialContext`, `ResourceContext`, and `metadata` (including `upstreamResults` during sequential multi-agent coordination and `missingDataFields`).
- `AgentResult` carries `domain`, `summary`, `requiresUserApproval`, `isOfflineGenerated`, `confidenceScore`, `contributingFactors`, and `disclaimer`.

## 3. Registered Agent Catalog (`AgentRegistry`)
All 6 domains are pre-registered with `isImplemented = false` until Phase 7 specialist implementations are plugged in:
1. `crop_intelligence` (`Crop Intelligence Agent`, offline-capable)
2. `weather_water` (`Weather & Water Agent`, offline-capable with cache)
3. `market_trade` (`Market & Trade Agent`, online-dependent for live prices)
4. `finance_risk` (`Finance & Risk Agent`, offline-capable)
5. `resource_sustainability` (`Resource & Sustainability Agent`, offline-capable)
6. `farm_operations` (`Farm Operations Agent`, offline-capable)


---

## Phase 7 Status Update
All 6 registered domains now have executable `SpecializedKrishivedaAgent` implementations via `createPopulatedAgentRegistry()` (`isImplemented: true`). Online-dependent feeds (live weather API, marketplace buyers/mandi prices, government schemes) expose typed gateway interfaces (`WeatherDataProvider`, `MarketIntelligenceGateway`, `SchemeAndInsuranceProvider`, `WasteMarketplaceGateway`) and return explicit unavailable/cached notices until connected.
