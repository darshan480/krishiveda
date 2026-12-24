# Farm Operations Agent (Phase 7)

**Location:** `lib/agents/specialized/farm_operations_agent.dart`

- **Capabilities:** Prioritizes overdue tasks, incorporates `WeatherWaterAgent` postponement signals via `upstreamResults`, checks harvest proximity, and avoids duplicate tasks.
- **Execution:** Proposes new tasks with `requiresUserApproval: true`; executed through `ApprovalManager` and `ToolExecutor` (`create_farming_task`) into SQLite `farming_tasks` and `agent_activities`.
- **Limitation:** Triggered on request/event; continuous background monitoring requires WorkManager scheduling in later phases.
