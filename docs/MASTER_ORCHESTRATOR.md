# KRISHIVEDA — Master AI Orchestrator (Phase 6)

**Location:** `lib/agents/orchestrator/master_ai_orchestrator.dart`

## 1. Execution Flow

1. **Intent Classification:** `DeterministicIntentRouter.classify(requestText)` identifies primary/secondary intents or returns `AgriculturalIntent.unknown`.
2. **Plan Generation:** `ExecutionPlanner.buildPlan(...)` creates ordered `ExecutionStep`s with dependencies, approval flags, and a `maxSteps` bound.
3. **Context Retrieval:** `FarmContextService.buildContext(...)` loads real SQLite farm/crop/task/finance data and records `missingDataFields`.
4. **Weather Cache Check:** `read_cached_weather` checks `weather_cache` without fabricating live forecasts.
5. **Multi-Agent Coordination:** Available agents execute sequentially within `stepTimeout`, passing `upstreamResults` in `AgentContext.metadata`. Unimplemented Phase 7 agents are honestly marked `partially_completed`.
6. **Conflict Resolution:** `RecommendationConflictResolver.resolve(...)` checks irrigation vs weather, crop vs missing soil, and stale/missing market/weather data.
7. **Approval Gating & Execution:** Consequential proposals (e.g., `create_farming_task`) are saved as `awaiting_approval` and executed in SQLite only when approved via `ApprovalManager`.
8. **Audit Persistence:** `ExecutionHistoryService` stores `AgentActivity`, `AgentRecommendation`, `AgentAction`, and `AgentExecutionLog`.

## 2. Supported Intents (13 + Unknown)
`crop_recommendation`, `crop_disease_assistance`, `crop_rotation`, `irrigation_planning`, `weather_risk`, `harvest_planning`, `mandi_price_information`, `buyer_matching`, `loan_affordability`, `government_scheme_assistance`, `waste_utilization`, `equipment_assistance`, `daily_farming_tasks`, `unknown`.
