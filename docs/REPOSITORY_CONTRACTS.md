# KRISHIVEDA — Repository Layer Contracts

All repository interfaces live in [repository_contracts.dart](file:///d:/KRISHIVEDA/lib/data/repositories/repository_contracts.dart) and share [SqliteBaseRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_base_repository.dart) to eliminate duplicated query/transaction logic and enforce `owner_id` isolation.

## Repository Status Matrix

| Interface | Implementation | Phase 2 Status | Supported Operations |
| :--- | :--- | :--- | :--- |
| `UserRepository` | [SqliteUserRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_user_repository.dart) | **Implemented** | Create/read/update/delete user, assign/list/remove multi-roles, save/get farmer profile |
| `FarmRepository` | [SqliteFarmRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_farm_repository.dart) | **Implemented** | Create, findById (scoped), listByOwner, searchByOwner, update, soft delete |
| `PlotRepository` | [SqlitePlotRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_farm_repository.dart) | **Implemented** | Create, findById (scoped), listByFarm, listByOwner, update, soft delete |
| `CropRepository` | [SqliteCropRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_crop_repository.dart) | **Implemented** | Crop CRUD, listByFarm/Plot/Owner, searchByOwner, disease & treatment logging |
| `FinanceRepository` | [SqliteFinanceRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_finance_repository.dart) | **Implemented** | Expense & income CRUD, category filtering, precision-safe integer paise totals |
| `TaskRepository` | [SqliteTaskRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_task_repository.dart) | **Implemented** | Task CRUD, filter by status/priority, searchByOwner, listByFarm |
| `AgentActivityRepository` | [SqliteAgentActivityRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_agent_activity_repository.dart) | **Implemented** | Log activity, findById, listByOwner/agent/farm, update action status & error |
| `SyncRepository` | [SqliteSyncRepository](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_sync_repository.dart) | **Implemented** | Enqueue, listPending, listByStatus, markSynced, markFailed, markConflict, countPending, purgeSynced |
| `MarketplaceRepository` | — | **Planned (Phase 4)** | Interface contract defined for `WasteListing` & marketplace queries |
| `NotificationRepository` | — | **Planned (Phase 3)** | Interface contract defined for unread notifications & read state |

## Ownership & Transaction Guarantees

1. **Ownership Isolation:** Every scoped read, search, update, and soft-delete filters on `owner_id = ? AND is_deleted = 0`.
2. **Atomic Sync Queueing:** `insertWithSync`, `updateWithSync`, and `softDeleteWithSync` execute both the entity mutation and `sync_queue_items` insertion inside one SQLite transaction.
3. **Parameterized Queries:** All SQL statements use positional `?` bindings via `sqflite`.


---

## Phase 5 Repository Additions

- `SoilAndWaterRepository` / `SqliteSoilAndWaterRepository` (`lib/data/repositories/sqlite_soil_water_repository.dart`): Scoped CRUD for `SoilProfile`, `WaterSource`, and `IrrigationProfile` with parent farm ownership verification and atomic sync queue writes.
- `CropRepository` / `SqliteCropRepository`: Extended with `addGrowthRecord`, `listGrowthRecordsForCrop`, `addHarvestRecord`, `listHarvestsForCrop`, and `listHarvestsByOwner`.
- `SqlitePlotRepository`: Enforces combined non-archived plot area <= parent `Farm.totalArea` via `AreaConverter`.


---

## Phase 9 Repository Additions

- `SqliteMarketplaceRepository`: CRUD, search, filter, and lifecycle transitions for `WasteListing`, `ProduceListing`, `BuyerRequirement`, `EquipmentListing`, `ColdStorageListing`, and `MarketplaceRequest`.
- `SqliteServicesRepository`: `LoanRecord` CRUD + payments, `InsuranceRecord` CRUD, verified `GovernmentScheme` seeding/lookup, `MandiPriceCache` lookup, and `SustainabilityMetricsSnapshot` computation.
