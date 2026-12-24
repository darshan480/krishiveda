# KRISHIVEDA — Shared Data Models & Agent Contracts

## 1. Common Model Standards (`base_entity.dart`)

All synchronizable domain entities inherit [SyncableEntity](file:///d:/KRISHIVEDA/lib/data/models/base_entity.dart) and enforce:
- `id`: UUID v4 string ([UuidGenerator](file:///d:/KRISHIVEDA/lib/core/utils/uuid_generator.dart))
- `ownerId`: User ownership identifier for strict query isolation
- `createdAt`, `updatedAt`, `lastSyncedAt`: UTC `DateTime` serialized as ISO-8601 strings
- `syncStatus`: `SyncStatus` (`pending`, `synced`, `failed`, `conflict`)
- `version`: Optimistic record version (`>= 1`, incremented on local updates)
- `isDeleted`: Soft-delete boolean (`0`/`1` in SQLite)
- `validate()`: Throws [ValidationException](file:///d:/KRISHIVEDA/lib/core/errors/database_exceptions.dart) on invalid inputs
- `toMap()`, `fromMap(...)`, and `copyWith(...)`

## 2. Implemented Models vs Planned Contracts

| File | Models | Status |
| :--- | :--- | :--- |
| [base_entity.dart](file:///d:/KRISHIVEDA/lib/data/models/base_entity.dart) | `SyncStatus`, `ModelCodec`, `SyncableEntity` | Implemented |
| [user_role.dart](file:///d:/KRISHIVEDA/lib/data/models/user_role.dart) | `UserRole` (7 ecosystem roles) | Implemented |
| [user_model.dart](file:///d:/KRISHIVEDA/lib/data/models/user_model.dart) | `UserModel`, `UserRoleAssignment`, `FarmerProfile` | Implemented (CRUD + Tests) |
| [user_model.dart](file:///d:/KRISHIVEDA/lib/data/models/user_model.dart) | `WorkerProfile`, `BuyerProfile` | Contract Model (Phase 3+/4+ Repo) |
| [farm_model.dart](file:///d:/KRISHIVEDA/lib/data/models/farm_model.dart) | `Farm`, `FarmPlot` | Implemented (CRUD + Tests) |
| [farm_model.dart](file:///d:/KRISHIVEDA/lib/data/models/farm_model.dart) | `SoilProfile`, `WaterSource` | Contract Model (Phase 3+ Repo) |
| [crop_model.dart](file:///d:/KRISHIVEDA/lib/data/models/crop_model.dart) | `CropRecord`, `CropDiseaseRecord`, `CropTreatmentRecord` | Implemented (CRUD + Tests) |
| [finance_model.dart](file:///d:/KRISHIVEDA/lib/data/models/finance_model.dart) | `ExpenseRecord`, `IncomeRecord` (paise INR) | Implemented (CRUD + Tests) |
| [finance_model.dart](file:///d:/KRISHIVEDA/lib/data/models/finance_model.dart) | `LoanRecord` | Contract Model (Phase 4+ Repo) |
| [task_model.dart](file:///d:/KRISHIVEDA/lib/data/models/task_model.dart) | `FarmingTask`, `TaskPriority`, `TaskStatus` | Implemented (CRUD + Tests) |
| [agent_model.dart](file:///d:/KRISHIVEDA/lib/data/models/agent_model.dart) | `AgentActivity` | Implemented (CRUD + Tests) |
| [agent_model.dart](file:///d:/KRISHIVEDA/lib/data/models/agent_model.dart) | `AgentRecommendation`, `AgentAction` | Contract Model (Phase 3+ Orchestrator) |
| [sync_queue_item.dart](file:///d:/KRISHIVEDA/lib/data/models/sync_queue_item.dart) | `SyncQueueItem`, `SyncOperationType` | Implemented (Queue + Tests) |
| [supporting_models.dart](file:///d:/KRISHIVEDA/lib/data/models/supporting_models.dart) | `NotificationRecord`, `WeatherCache`, `WasteListing` | Contract Model (Phase 3+/4+ Repo) |

## 3. Shared AI Agent Data Contracts (No Intelligence Implemented Yet)

Located in [agent_contexts.dart](file:///d:/KRISHIVEDA/lib/agents/contracts/agent_contexts.dart) and [agent_interface.dart](file:///d:/KRISHIVEDA/lib/agents/base/agent_interface.dart):
- `FarmContext`: Farm area, location, soil pH/NPK, water source, irrigation method
- `CropContext`: Active crop record, variety, sowing date, growth stage, recent diseases
- `WeatherContext`: Cached weather metrics, fetch timestamp, `isStale`, `isDemoData`
- `FinancialContext`: Farm expenses, income, outstanding loans in integer paise (`netBalancePaise`)
- `ResourceContext`: Pending tasks, water sources, estimated waste, available equipment
- `AgentContext`: Unified request envelope combining active roles, offline flag, and typed domain contexts
- `AgentResult`: Standardized output containing summary, `requiresUserApproval`, `isOfflineGenerated`, `confidenceScore`, `contributingFactors`, and `disclaimer`


---

## Phase 5 Model Additions

- `IrrigationProfile` (`lib/data/models/farm_model.dart`): Irrigation method, last/planned irrigation timestamps, water usage (liters), notes.
- `CropGrowthRecord` & `HarvestRecord` (`lib/data/models/crop_model.dart`): Growth observation timeline entries and harvest yield/waste breakdown validation (`marketable + recoverableWaste + unusableWaste <= quantityKg`).
- `Farm`, `FarmPlot`, `SoilProfile`, `WaterSource`, `CropRecord`, `CropDiseaseRecord`, and `FarmingTask` extended with Phase 5 fields (`isArchived`, `moisturePct`, `diagnosisStatus`, `season`, etc.) and validation rules.
