# KRISHIVEDA — Agent Approval System (Phase 6)

**Location:** `lib/agents/orchestrator/approval_manager.dart`

## 1. Safety & Ownership Guarantees
- Consequential tools (`create_farming_task`, `update_farming_task`) cannot run through `ToolExecutor` unless `userApproved == true`.
- `ApprovalManager` scopes every lookup and update by `ownerId` (`findActionById(actionId, ownerId: ...)`), blocking cross-account approvals.
- Approved actions cannot be re-executed once they leave `awaiting_approval`.

## 2. Lifecycle States (`AgentAction.actionStatus`)
- `awaiting_approval` → waiting for farmer decision in `KrishiAiTab`.
- `executed` → user tapped **Approve & Execute** and `ToolExecutor` succeeded in SQLite.
- `failed` → user approved, but validation/execution failed (error recorded in `agent_actions` and `agent_execution_logs`).
- `rejected` → user tapped **Reject**.
- `cancelled` → cancelled before execution.
