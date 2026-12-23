# KRISHIVEDA — Offline Synchronization Design (Foundation)

## 1. Phase 2 Scope

Phase 2 implements the **local offline synchronization foundation** in SQLite (`sync_queue_items` + [SqliteSyncRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_sync_repository.dart)) without integrating Supabase networking yet.

## 2. Synchronization States (`SyncStatus`)

| State | Meaning |
| :--- | :--- |
| `pending` | Created or updated locally; awaiting future upload to Supabase |
| `synced` | Successfully reconciled with cloud database |
| `failed` | Upload attempt failed; `retry_count` incremented and `last_error` recorded |
| `conflict` | Remote version mismatch detected; flagged for safe resolution |

## 3. Queue Schema (`sync_queue_items`)

- `id`: UUID v4 primary key
- `owner_id`: User owning the mutated record
- `entity_type`: Target table name (e.g., `farms`, `crop_records`, `expense_records`)
- `entity_id`: UUID of the modified entity
- `operation_type`: `create` | `update` | `delete`
- `payload_json`: JSON snapshot of the entity state at mutation time
- `status`: `SyncStatus` (`pending`, `synced`, `failed`, `conflict`)
- `retry_count`: Integer failure counter
- `last_error`: Most recent synchronization or conflict error text
- `created_at`, `updated_at`: UTC ISO-8601 timestamps

## 4. Atomic Recording Flow

1. A repository validates the domain model (`entity.validate()`).
2. `SqliteDatabaseService.runInTransaction` opens an atomic SQLite transaction.
3. The entity row is inserted, updated (incrementing `version`), or soft-deleted (`is_deleted = 1`).
4. Inside the **same transaction**, `enqueueSyncInTxn` writes a corresponding `SyncQueueItem`.
5. If either step fails, SQLite rolls back the entire transaction so local state and the sync queue never diverge.

## 5. Future Supabase Integration Path (Phase 3+)

- Background worker (Android WorkManager) will drain `SyncRepository.listPending()` in `created_at ASC` order when connectivity is online.
- Cloud responses will compare `version` and `updated_at` (UTC) to mark items `synced`, `failed` (with retry backoff), or `conflict`.
