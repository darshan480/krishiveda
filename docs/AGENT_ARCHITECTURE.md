# KRISHIVEDA — Agent Architecture (Phase 6)

**Status:** Master AI Orchestrator & Registry Implemented (`feature/app-ui`)

## 1. Overview

KRISHIVEDA uses a lightweight, UI-independent multi-agent orchestration layer under `lib/agents/orchestrator/` that works offline on Android using local SQLite repositories and `FarmContextService`.

## 2. Core Components

1. **MasterAiOrchestrator (`master_ai_orchestrator.dart`):** Central coordinator handling natural-language requests and structured events.
2. **AgentRegistry (`agent_registry.dart`):** Catalog of the 6 specialized agent domains (`crop_intelligence`, `weather_water`, `market_trade`, `finance_risk`, `resource_sustainability`, `farm_operations`) with capability lookup and honest unavailable-agent reporting.
3. **DeterministicIntentRouter (`intent_router.dart`):** Offline keyword/phrase classifier supporting 13 agricultural intents + `unknown`, implementing `IntentClassifier` for future optional LLM upgrades.
4. **AgriculturalEventProcessor (`agricultural_event.dart`):** Routes 10 structured event types with deterministic deduplication.
5. **FarmContextService (`../services/farm_context_service.dart`):** Retrieves owned farms, plots, soil, water, irrigation, crops, tasks, and financial totals without fabricating missing data.
6. **ExecutionPlanner (`execution_plan.dart`):** Builds bounded, dependency-ordered `ExecutionPlan`s with explicit lifecycle states.
7. **ToolRegistry & ToolExecutor (`tool_registry.dart`):** Validates ownership and approval policies before running 10 real SQLite-backed tools.
8. **ApprovalManager (`approval_manager.dart`):** Persists pending `AgentAction`s and executes consequential tools only after explicit user confirmation.
9. **RecommendationConflictResolver (`conflict_resolver.dart`):** Applies safety-first rules when weather, tasks, or missing/stale data conflict.
10. **ExecutionHistoryService (`execution_history_service.dart`):** Persists `AgentActivity`, `AgentRecommendation`, `AgentAction`, and `AgentExecutionLog` in SQLite.
