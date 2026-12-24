# KRISHIVEDA — SQLite Database Schema (v2)

## 1. Architecture Overview

- **Engine:** SQLite via `sqflite` (`krishiveda.db`, schema version `2`, non-destructive v1 → v2 migration in [DatabaseMigrator](file:///d:/KRISHIVEDA/lib/core/database/migrations/database_migrator.dart))
- **Foreign Keys:** Enforced on every open/configure (`PRAGMA foreign_keys = ON`)
- **Identifiers:** UUID v4 (`TEXT PRIMARY KEY`) for offline-safe creation and future Supabase PostgreSQL alignment
- **Timestamps:** UTC ISO-8601 strings (`created_at`, `updated_at`, `last_synced_at`)
- **Precision-Safe Money:** Integer paise (`INTEGER`, INR * 100) for all financial, loan, EMI, wage, and marketplace amounts
- **Security:** No plaintext passwords or authentication tokens are stored in SQLite

## 2. Entity Relationship Diagram

```mermaid
erDiagram
    users ||--o{ user_roles : has
    users ||--o| farmer_profiles : extends
    users ||--o| worker_profiles : extends
    users ||--o| buyer_profiles : extends
    users ||--o| user_preferences : configures
    users ||--o{ farms : owns
    users ||--o{ notification_records : receives
    users ||--o{ produce_listings : publishes
    users ||--o{ waste_listings : publishes

    farms ||--o{ farm_plots : contains
    farms ||--o{ soil_profiles : tracks
    farms ||--o{ water_sources : uses
    farms ||--o{ irrigation_profiles : configures
    farms ||--o{ expense_records : incurs
    farms ||--o{ income_records : earns
    farms ||--o{ farming_tasks : schedules
    farms ||--o{ agent_recommendations : informs
    farms ||--o{ weather_cache : caches

    farm_plots ||--o{ crop_records : hosts
    crops ||--o{ crop_records : categorizes
    crop_records ||--o{ crop_growth_records : logs
    crop_records ||--o{ crop_disease_records : records
    crop_records ||--o{ crop_treatment_records : applies
    crop_records ||--o{ harvest_records : yields
    crop_records ||--o{ agent_recommendations : informs

    crop_disease_records ||--o{ crop_treatment_records : treated_by
    farming_tasks ||--o{ task_schedules : repeats
    farming_tasks ||--o{ worker_assignments : assigns
    loan_records ||--o{ emi_records : schedules

    agent_recommendations ||--o{ agent_actions : proposes
    agent_actions ||--o{ agent_execution_logs : logs
    agent_activities ||--o{ agent_execution_logs : logs
```

## 3. Complete Table Inventory (46 Tables)

### A. User and Role Management
| Table | Phase 2 Status | Notes |
| :--- | :--- | :--- |
| `users` | Implemented (Schema + Model + Repo) | No passwords/auth secrets |
| `user_roles` | Implemented (Schema + Model + Repo) | Multi-role per user (`UNIQUE(user_id, role_id)`) |
| `farmer_profiles` | Implemented (Schema + Model + Repo) | 1:1 with `users` |
| `worker_profiles` | Schema + Model Contract | Phase 3+ repo |
| `buyer_profiles` | Schema + Model Contract | Phase 4+ repo |
| `seller_profiles` | Schema Documented | Phase 4+ |
| `equipment_provider_profiles` | Schema Documented | Phase 5+ |
| `cold_storage_provider_profiles` | Schema Documented | Phase 4+ |
| `expert_profiles` | Schema Documented | Phase 5+ |

### B. Farm Management
| Table | Phase 2 Status | Deletion Policy |
| :--- | :--- | :--- |
| `farms` | Implemented (Schema + Model + Repo) | `owner_id` -> `users(id) ON DELETE CASCADE` |
| `farm_plots` | Implemented (Schema + Model + Repo) | `farm_id` -> `farms(id) ON DELETE CASCADE` |
| `soil_profiles` | Schema + Model Contract | `farm_id` -> `CASCADE`, `plot_id` -> `SET NULL` |
| `water_sources` | Schema + Model Contract | `farm_id` -> `CASCADE` |
| `irrigation_profiles` | Schema Documented | `farm_id` -> `CASCADE`, `plot_id` / `water_source_id` -> `SET NULL` |

### C. Crop Management
| Table | Phase 2 Status | Deletion Policy |
| :--- | :--- | :--- |
| `crops` | Schema Documented | Reference catalog |
| `crop_records` | Implemented (Schema + Model + Repo) | `farm_id` / `plot_id` -> `CASCADE` |
| `crop_growth_records` | Schema Documented | `crop_record_id` -> `CASCADE` |
| `crop_disease_records` | Implemented (Schema + Model + Repo) | `crop_record_id` -> `CASCADE` |
| `crop_treatment_records` | Implemented (Schema + Model + Repo) | `crop_record_id` -> `CASCADE`, `disease_record_id` -> `SET NULL` |
| `harvest_records` | Schema Documented | `crop_record_id` -> `CASCADE` |

### D. Financial Management
| Table | Phase 2 Status | Precision |
| :--- | :--- | :--- |
| `expense_records` | Implemented (Schema + Model + Repo) | `amount_paise INTEGER` |
| `income_records` | Implemented (Schema + Model + Repo) | `amount_paise INTEGER` |
| `loan_records` | Schema + Model Contract | `principal_paise`, `outstanding_paise` |
| `emi_records` | Schema Documented | `amount_paise INTEGER` |

### E. Agricultural Operations
| Table | Phase 2 Status | Notes |
| :--- | :--- | :--- |
| `farming_tasks` | Implemented (Schema + Model + Repo) | Farm/plot/crop linked |
| `task_schedules` | Schema Documented | Recurrence & reminders |
| `worker_assignments` | Schema Documented | `wage_paise INTEGER` |
| `irrigation_schedules` | Schema Documented | Smart irrigation plans |

### F. Marketplace
`produce_listings`, `waste_listings` (Schema + Model Contract), `buyer_requirements`, `equipment_listings`, `cold_storage_listings`, `marketplace_requests` (Schema Documented for Phase 4–5).

### G. AI Agent Infrastructure
| Table | Phase 2 Status | Notes |
| :--- | :--- | :--- |
| `agent_activities` | Implemented (Schema + Model + Repo) | Audit log with `requires_user_approval`, `error_message` |
| `agent_recommendations` | Schema + Model Contract | Linked to `farms` and `crop_records` |
| `agent_actions` | Schema + Model Contract | Linked to `agent_recommendations` |
| `agent_execution_logs` | Schema Documented | Execution diagnostics |

### H. Supporting Models
`sync_queue_items` (Implemented: Schema + Model + Repo), `notification_records` (Schema + Model Contract), `weather_cache` (Schema + Model Contract), `mandi_price_cache`, `government_schemes`, `insurance_records`, `sustainability_records`, `user_preferences` (Schema Documented).

## 4. Modular Schema Source Files
- [database_constants.dart](file:///d:/KRISHIVEDA/lib/core/database/database_constants.dart)
- [core_tables_sql.dart](file:///d:/KRISHIVEDA/lib/core/database/schema/core_tables_sql.dart)
- [ecosystem_tables_sql.dart](file:///d:/KRISHIVEDA/lib/core/database/schema/ecosystem_tables_sql.dart)
- [database_migrator.dart](file:///d:/KRISHIVEDA/lib/core/database/migrations/database_migrator.dart)
- [sqlite_database_service.dart](file:///d:/KRISHIVEDA/lib/core/database/sqlite_database_service.dart)


---

## Phase 5 Schema Migration (v2 → v3)

`DatabaseMigrator._migrateV2ToV3` adds the following nullable/defaulted columns idempotently without altering existing rows:
- `farms`: `ownership_type`, `photo_path`, `notes`, `is_archived`
- `farm_plots`: `notes`, `is_archived`
- `soil_profiles`: `moisture_pct`, `source_notes`
- `irrigation_profiles`: `last_irrigated_at`, `planned_irrigation_at`, `water_usage_liters`, `notes`
- `crop_records`: `cultivated_area`, `area_unit`, `season`, `estimated_yield_kg`, `notes`
- `crop_growth_records`: `plant_condition`, `height_cm`, `photo_path`
- `crop_disease_records`: `diagnosis_status`, `affected_area`, `recovery_status`, `follow_up_at`
- `harvest_records`: `unit_name`, `expected_yield_kg`, `marketable_quantity`, `recoverable_waste_kg`, `unusable_waste_kg`
- `farming_tasks`: `is_archived`


---

## Phase 9 Schema Migration (v3 → v4)

`DatabaseMigrator._migrateV3ToV4` adds non-destructive columns to:
- `produce_listings`: `unit_name`, `harvest_date`, `available_from`, `description`, `photo_path`
- `waste_listings`: `crop_record_id`, `title`, `unit_name`, `recoverable_quantity`, `waste_condition`, `contamination_status`, `available_from`, `description`, `photo_path`
