# KRISHIVEDA — Agent Tool Registry (Phase 6)

**Location:** `lib/agents/orchestrator/tool_registry.dart`

## 1. Risk Classification
- `readOnly`: Safe automatic execution (`read_farm_info`, `read_crop_records`, `read_farming_tasks`, `read_cached_weather`, `read_financial_summary`).
- `lowRiskLocal`: Local audit/notification writes (`record_recommendation`, `record_agent_activity`, `create_notification_event`).
- `consequential`: Blocked by `ToolExecutor` unless `userApproved == true` (`create_farming_task`, `update_farming_task`).

## 2. Registered Tools (10)
1. `read_farm_info` (`FarmRepository`, `PlotRepository`)
2. `read_crop_records` (`CropRepository`)
3. `read_farming_tasks` (`TaskRepository`)
4. `create_farming_task` (`TaskRepository`, `FarmRepository`)
5. `update_farming_task` (`TaskRepository`)
6. `read_cached_weather` (`SqliteWeatherCacheRepository`) — returns explicit `unavailable` when no cache exists; marks expired cache as `STALE`.
7. `read_financial_summary` (`FinanceRepository`, integer paise)
8. `record_recommendation` (`AgentAuditRepository`)
9. `record_agent_activity` (`AgentActivityRepository`)
10. `create_notification_event` (`SqliteNotificationRepository`)

Unregistered tools return `ToolResult.unavailable(...)` and are never faked.
