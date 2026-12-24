# KRISHIVEDA – Offline-to-Online Synchronization Engine

## Implementation
- `lib/core/sync/sync_engine.dart`: `SyncEngine`, `RemoteSyncAdapter`, `SupabaseRemoteSyncAdapter`, `SyncStatusSnapshot`.
- `lib/features/more/presentation/screens/sync_status_screen.dart`: `SyncStatusScreen`.

## Key Guarantees
1. **Account Isolation:** `synchronizeNow(ownerId)` and `retryFailed(ownerId)` only process `sync_queue_items` matching the authenticated `ownerId`.
2. **Dependency Ordering:** Mutations are pushed in strict parent-before-child order (`users` -> `user_roles` -> `farms` -> `farm_plots` -> `crop_records` -> `harvest_records` -> `farming_tasks` -> `expense_records` / `income_records` -> marketplace tables -> `community_posts` -> `community_comments`).
3. **Conflict Detection:** Updates to critical transactional tables (`expense_records`, `income_records`, `marketplace_requests`, `loan_records`) compare local vs. remote `version` before overwriting; mismatches are flagged as `SyncStatus.conflict` without silent data loss.
4. **Bounded Retries:** Failed pushes increment `retry_count` up to `maxRetries = 5`, with manual retry via `SyncStatusScreen`.
