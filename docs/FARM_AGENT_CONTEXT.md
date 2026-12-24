# KRISHIVEDA — Digital Farm Context for AI Agents (Phase 5)

**Status:** Implemented (`lib/agents/services/farm_context_service.dart`)  
**Owner:** Darshan (UI/Local Data) → Consumed by Archana (Master AI Orchestrator & 6 Agents)

## 1. Purpose

`FarmContextService` is a UI-independent service that reads local SQLite repositories and assembles structured, ownership-scoped agricultural context without fabricating missing measurements.

## 2. Output Contract (`DigitalFarmContextBundle`)

`buildContext({required String userId, required String activeRoleId, required bool isOffline, String? farmId, String localeCode = 'en'})` returns:

- `agentContext` (`AgentContext`):
  - `activeRoleIds`, `isOffline`, `farmId`, `localeCode`
  - `farmContext` (`FarmContext`): farm location, area (converted to acres), soil type, soil pH, primary water source, irrigation method.
  - `cropContext` (`CropContext`): active crop name, variety, sowing date, growth stage, expected harvest date, previous crop.
  - `financialContext` (`FinancialContext`): expense and income totals in integer paise.
  - `resourceContext` (`ResourceContext`): recoverable agricultural waste summary from `HarvestRecord`s and water availability.
- Full typed collections for deeper reasoning: `plots`, `soilProfiles`, `waterSources`, `irrigationProfiles`, `activeCrops`, `historicalCrops`, `growthRecords`, `diseaseRecords`, `treatmentRecords`, `harvestHistory`, `upcomingTasks`.
- `missingDataFields` (`List<String>`): Explicit markers (e.g., `user_profile`, `farm`, `plots`, `soil_profile`, `water_source`, `irrigation_profile`, `active_crops`) so agents prompt the farmer or fall back safely instead of guessing.

## 3. Master AI Orchestrator Integration

1. Instantiate `FarmContextService` using the shared `UserRepository`, `FarmRepository`, `PlotRepository`, `SoilAndWaterRepository`, `CropRepository`, `TaskRepository`, and `FinanceRepository`.
2. Call `buildContext(...)` when an event triggers (user query, scheduled check, or disease scan).
3. Pass `bundle.agentContext` to the selected specialized agents, and inspect `bundle.missingDataFields` before generating recommendations.
