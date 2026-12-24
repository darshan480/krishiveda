# KRISHIVEDA — System & Multi-Agent Architecture

## 1. High-Level System Architecture

```text
+-------------------------------------------------------------------+
|                   KRISHIVEDA Android App (Flutter)                |
|  - Role-Based Navigation & UI      - Animated AI Robot Companion  |
|  - Regional Voice (TTS / STT)      - Local Notifications & Sync   |
+---------------------------------+---------------------------------+
                                  |
          +-----------------------+-----------------------+
          v                                               v
+-------------------------------+       +---------------------------+
|   On-Device Engine (Offline)  |       |  Local Storage (SQLite)   |
|  - TFLite / LiteRT Models     |       |  - Digital Farm Profile   |
|  - Rule / Math Predictors     |       |  - Cached Weather/Mandi   |
|  - Local Agent Orchestration  |       |  - Pending Sync Queue     |
+---------------+---------------+       +-------------+-------------+
                |                                     |
                +------------------+------------------+
                                   | (When Online)
                                   v
+-------------------------------------------------------------------+
|              Python FastAPI Backend & Cloud Services              |
|  - Master AI Orchestrator & Collaborative Agents                  |
|  - TensorFlow / Keras / Scikit-learn Services                     |
|  - Supabase PostgreSQL (Free Tier)                                |
|  - Optional Free/Open External LLM Providers                      |
+-------------------------------------------------------------------+
```

## 2. Flutter Application Modular Structure (`lib/`)

- `lib/main.dart`: Application entrypoint.
- `lib/app/`: Root `KrishivedaApp` widget (`krishiveda_app.dart`) and role-aware `AppRoutes` (`navigation/app_routes.dart`).
- `lib/core/`:
  - `constants/`: Application identity (`KRISHIVEDA`, tagline, Android package ID).
  - `database/`: Modular SQLite persistence (`database_constants.dart`, `schema/`, `migrations/database_migrator.dart`, `sqlite_database_service.dart`).
  - `errors/`: Typed persistence and validation exceptions (`AppDatabaseException`, `ValidationException`).
  - `theme/`: Material 3 light and dark themes (`AppTheme`).
  - `localization/`: Supported locales (`en`, `hi`, extensible) and Flutter localization delegates.
  - `services/`: Contracts for `DatabaseService` (SQLite transactions/lifecycle) and `ConnectivityService` (offline/stale awareness).
  - `utils/`: `UuidGenerator` for offline-first RFC 4122 v4 identifiers.
- `lib/agents/`:
  - `base/`: `KrishivedaAgent`, `AgentDomain`, `AgentContext`, and `AgentResult` interfaces enforcing explainability, offline reporting, and explicit user-approval flags.
  - `contracts/`: UI-independent `FarmContext`, `CropContext`, `WeatherContext`, `FinancialContext`, and `ResourceContext` snapshots.
- `lib/data/`:
  - `models/`: Shared `SyncableEntity` base, `UserRole`, user/farm/crop/finance/task/agent/sync models, and supporting contracts (46 SQLite tables defined).
  - `repositories/`: `BaseRepository`, `repository_contracts.dart`, `SqliteBaseRepository`, and SQLite implementations for Users, Farms, Plots, Crops, Finance, Tasks, AgentActivity, and SyncQueue.
- `lib/features/`: Feature-sliced modules:
  - `launch/`: Initial branded launch fallback.
  - `auth/`: Phase 3A authentication foundation (`domain/`, `data/`, `presentation/`, screens, and `AuthenticationGuard`).
- `lib/shared/widgets/`: Reusable UI components (`AppBrandMark`, future robot companion widgets).

## 3. Multi-Agent Architecture

All agents share the Digital Farm Profile and communicate via standardized `AgentContext` / `AgentResult` contracts.

### Master AI Orchestrator
- Event detection
- Context retrieval from the Digital Farm Profile
- Agent selection, reasoning, and planning
- Multi-agent coordination
- Authorized action execution (requiring user confirmation for consequential actions)
- Activity logging (AI Agent Activity History)

### 1. Crop Intelligence Agent
- Crop recommendations
- Crop rotation
- Crop disease detection (on-device TFLite vision + metadata)
- Early disease risk prediction
- Crop growth monitoring
- Harvest estimation

### 2. Weather & Water Agent
- Weather monitoring
- Weather-related risk assessment
- Smart irrigation planning
- Water conservation
- Water recycling recommendations

### 3. Market & Trade Agent
- Buyer-seller matching
- Mandi price monitoring
- Cold storage recommendations
- Produce selling opportunities

### 4. Finance & Risk Agent
- Loan affordability calculations
- Financial assistance
- Government scheme matching
- Crop insurance guidance
- Loan repayment reminders
- Expense and profit analysis

### 5. Resource & Sustainability Agent
- Agricultural waste recycling
- Waste-to-Wealth marketplace matching
- Equipment sharing
- Resource optimization
- Sustainability impact calculations

### 6. Farm Operations Agent
- Personalized daily farming tasks
- Task scheduling and rescheduling
- Workforce management
- Farming reminders
- Proactive notifications

## 4. Offline & Synchronization Strategy (>= 50% Offline Target)

- **Local-First Reads:** Screens and offline-capable agents read directly from SQLite.
- **Explicit Staleness:** Cached external feeds (mandi prices, weather forecasts) store sync timestamps and render stale-data warnings when offline or expired.
- **Deferred Mutations:** Marketplace/task/profile updates created offline enter a local queue and synchronize with Supabase PostgreSQL / FastAPI when connectivity returns.
- **Background Execution:** Android WorkManager triggers periodic sync, irrigation/task reminders, and proactive alerts.


---

## Phase 5 Additions (Digital Farm Profile & Crop Management)

- Added `lib/core/utils/area_converter.dart` for `acre`/`hectare`/`sqm`/`guntha` unit normalization.
- Added `lib/agents/services/farm_context_service.dart` (`FarmContextService` + `DigitalFarmContextBundle`) as the UI-independent bridge between SQLite farm/crop/task/finance repositories and Archana's Master AI Orchestrator.
- Expanded `lib/features/farm/`, `lib/features/crop/`, and `lib/features/tasks/` with full offline-first CRUD screens (`MyFarmTab`, `FarmFormScreen`, `FarmDetailScreen`, `SoilProfileScreen`, `WaterIrrigationScreen`, `MyCropsScreen`, `CropFormScreen`, `CropDetailScreen`, `FarmingTasksScreen`).


---

## Phase 6 Additions (Master AI Orchestrator)

- Implemented `lib/agents/orchestrator/` (`MasterAiOrchestrator`, `AgentRegistry`, `DeterministicIntentRouter`, `AgriculturalEventProcessor`, `ExecutionPlanner`, `ToolRegistry`/`ToolExecutor`, `ApprovalManager`, `RecommendationConflictResolver`, `ExecutionHistoryService`).
- Added `AgentExecutionLog`, `SqliteAgentAuditRepository`, `SqliteNotificationRepository`, and `SqliteWeatherCacheRepository` using existing SQLite v3 tables.
- Connected `OrchestratorController`, `KrishiAiTab`, and `AgentActivityHistoryScreen` in `lib/features/ai_companion/` and `lib/main.dart`.


---

## Phase 7 Additions (Six Specialized AI Agents)

- Added `lib/agents/knowledge/agricultural_rules.dart` (documented ICAR-referenced crop suitability, rotation, and Waste-to-Wealth safety heuristics).
- Implemented all 6 specialized agents under `lib/agents/specialized/` (`CropIntelligenceAgent`, `WeatherWaterAgent`, `MarketTradeAgent`, `FinanceRiskAgent`, `ResourceSustainabilityAgent`, `FarmOperationsAgent`) and `createPopulatedAgentRegistry()`.
- Wired Workflows A, B, and C in `MasterAiOrchestrator` & `DeterministicIntentRouter`, and displayed collaborating agent evidence, freshness, and disclaimers in `KrishiAiTab`.


---

## Phase 8 Additions (Machine Learning & Personalized Prediction Engine)

- Added `lib/core/ml/` (`DiseaseImagePreprocessor`, `DiseaseTfliteService`, `CropRfInferenceService`, `PersonalizedPredictionEngine`, `ml_prediction_models.dart`).
- Bundled offline models in `assets/models/disease/` and `assets/models/crop_recommendation/`.
- Added `CropDiseaseDetectionScreen` and `CropRecommendationScreen` under `lib/features/crop/presentation/screens/`, wired to `QuickServicesSection` and `KrishiAiTab`.
- Extended `CropIntelligenceAgent`, `MasterAiOrchestrator`, and `OrchestratorController` with `submitDiseaseWorkflow(...)` for end-to-end ML-to-task execution.


---

## Phase 9 Additions (Marketplaces, Waste-to-Wealth & Dedicated Services)

- Extended SQLite schema to v4 (`_migrateV3ToV4`) for `waste_listings` and `produce_listings` fields.
- Added `ProduceListing`, `BuyerRequirement`, `EquipmentListing`, `ColdStorageListing`, `MarketplaceRequest`, `LoanRecord`, `InsuranceRecord`, `GovernmentScheme`, `MandiPriceCache`.
- Implemented `SqliteMarketplaceRepository` and `SqliteServicesRepository`.
- Added marketplace tools (`create_waste_listing_draft`, `create_produce_listing_draft`, `read_*`) and end-to-end Waste-to-Wealth approval workflow in `MasterAiOrchestrator` and `MarketTradeAgent`.
- Built `WasteMarketplaceScreen`, `ProduceMarketplaceScreen`, `FinanceLoansScreen`, `EquipmentAndStorageScreen`, `SchemesAndInsuranceScreen`, `SustainabilityDashboardScreen`, and `MandiAndKnowledgeScreen`.
