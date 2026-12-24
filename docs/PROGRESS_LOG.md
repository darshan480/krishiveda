# KRISHIVEDA — Development Progress Log

## Phase 1: Project Foundation (2026-12-22)

### Environment Diagnosis & Resolution
- Verified workspace `d:\KRISHIVEDA` was initially empty.
- Diagnosed why initial sandboxed `flutter` commands hung: `D:\flutter\flutter\bin\internal\shared.bat` spins in `:acquire_lock` when `D:\flutter\flutter\bin\cache\flutter.bat.lock` is outside the sandbox write boundary. Running Flutter commands with sandbox bypass resolved the hang cleanly.
- Verified Flutter `3.44.4` (stable), Dart `3.12.2`, Android Studio bundled JBR (`OpenJDK 21.0.8`), Android SDK (`android-36`, build-tools `36.1.0`, `adb.exe`, accepted licenses), Git `2.54.0.windows.1`, and Python `3.14.3`.

### Implemented Foundation
- Initialized Flutter Android application (`krishiveda`) with display name `KRISHIVEDA` and package identifier `com.krishiveda.app`.
- Established modular `lib/` architecture: `app/`, `core/`, `agents/base/`, `data/models/`, `data/repositories/`, `features/launch/`, and `shared/widgets/`.
- Added Material 3 light and dark theme support (`AppTheme`), localization delegates (`AppLocalizationsConfig`), and initial architectural contracts (`DatabaseService`, `ConnectivityService`, `BaseRepository`, `KrishivedaAgent`, `UserRole`).
- Built minimal `LaunchScreen` displaying `KRISHIVEDA` and `Rooted in Agriculture. Powered by Intelligence.`.
- Created `backend/` FastAPI & ML directory skeleton.
- Initialized Git repository and expanded `.gitignore` for Flutter, Android, Python, and secret protection.
- Authored project documentation suite (`README.md` and `docs/*`).
- Verified `flutter pub get`, `flutter analyze` (0 issues), `flutter test` (2/2 passing), initial debug APK build (`build/app/outputs/flutter-apk/app-debug.apk`), and live launch on Android emulator `Medium_Phone_API_36.1` (`emulator-5554`) via `flutter run`.
- Adopted iterative workflow rule: use `flutter run`, hot reload, `flutter analyze`, and `flutter test` during development; build the final release APK only in the deployment phase.

### Next Recommended Phase
- **Phase 2:** Local SQLite schema & `DatabaseService` implementation, Digital Farm Profile models & CRUD, multi-role registration/selection (prioritizing Farmer, Farm Worker, Buyer), and offline sync foundation.

---

## Phase 2: Local Database and Shared Data Models (2026-12-23)

### Implemented Database & Data Layer
- Added compatible stable dependencies: `sqflite ^2.4.8`, `path ^1.9.1`, `path_provider ^2.1.6`, `uuid ^4.7.0`, and dev dependency `sqflite_common_ffi ^2.4.8` (configured via `hooks.user_defines.sqlite3` to use Windows `winsqlite3` during desktop tests).
- Built modular SQLite database layer: `DatabaseConstants` (`krishiveda.db`, v1), `CoreTablesSql`, `EcosystemTablesSql` (46 tables + indexes), `DatabaseMigrator` (`PRAGMA foreign_keys = ON`), and singleton `SqliteDatabaseService` with transaction support.
- Implemented shared validation, UTC timestamps, soft-delete/version metadata, and domain models (`UserModel`, `UserRoleAssignment`, `FarmerProfile`, `Farm`, `FarmPlot`, `CropRecord`, `CropDiseaseRecord`, `CropTreatmentRecord`, `ExpenseRecord`, `IncomeRecord`, `FarmingTask`, `AgentActivity`, `SyncQueueItem`) plus contracts for secondary entities.
- Implemented shared UI-independent agent data contracts (`FarmContext`, `CropContext`, `WeatherContext`, `FinancialContext`, `ResourceContext`, `AgentContext`, `AgentResult`).
- Built `SqliteBaseRepository` and 8 concrete repositories (`User`, `Farm`, `Plot`, `Crop`, `Finance`, `Task`, `AgentActivity`, `Sync`) with `owner_id` isolation and atomic sync queue insertion.
- Initialized `SqliteDatabaseService.instance` on app startup in `main.dart` without altering Phase 1 UI.
- Verified `flutter analyze` (0 issues), `flutter test` (11/11 tests passing), and live Android emulator launch (`flutter run -d emulator-5554` creating `krishiveda.db`).
- Created `docs/DATABASE_SCHEMA.md` (with Mermaid ER diagram), `docs/DATA_MODELS.md`, `docs/REPOSITORY_CONTRACTS.md`, and `docs/OFFLINE_SYNC_DESIGN.md`.

### Next Recommended Phase
- **Phase 3:** Authentication & multi-role onboarding UI (Farmer, Farm Worker, Buyer), Digital Farm Profile & Crop Management screens, and initial offline AI/notification workflows.

---

## Phase 3A: Authentication Foundation (2026-12-23)

### Implemented Authentication Architecture
- Added compatible stable dependencies: `supabase_flutter ^2.18.6` and `flutter_secure_storage ^11.2.0`.
- Added environment-based `SupabaseConfig` (`SUPABASE_URL`, `SUPABASE_ANON_KEY` / `SUPABASE_PUBLISHABLE_KEY`) via `--dart-define` with zero hardcoded secrets and no service-role keys.
- Created modular auth layer under `lib/features/auth/`: `AuthStatus`, `AuthUser`, `AuthSession`, `AuthState`, `AuthService`, `SupabaseAuthService`, `SessionManager`, `SecureStorageSessionManager`, `AuthRepository`, `AuthController`, and `AuthenticationGuard`.
- Integrated `UserPreferences` model and `SqliteUserPreferencesRepository` with existing Phase 2 SQLite `user_preferences` table (no destructive schema changes).
- Built responsive light/dark auth screens: `SplashScreen`, `WelcomeScreen`, `LoginScreen`, `RegisterScreen` (optional phone, no SMS OTP), `ForgotPasswordScreen`, `EmailVerificationScreen`, and `AuthenticatedPlaceholderScreen`.
- Wired authentication-aware navigation (`Splash → Welcome/Login/Register/Forgot/Verify → Guarded /home`).
- Preserved all 11 Phase 1–2 tests and added 8 new Phase 3A tests (19/19 passing using mocked `AuthService` + real SQLite FFI where appropriate).
- Created `docs/AUTHENTICATION_DESIGN.md` and `docs/SUPABASE_SETUP.md`.
- Resolved Windows cross-drive Kotlin incremental compile error (`C:` Pub cache vs `D:` project) by adding `kotlin.incremental=false` to `android/gradle.properties`.
- Verified live Android launch via `flutter run -d emulator-5554`: SQLite initialized (`krishiveda.db (v1)`) and honest unconfigured Supabase notice logged cleanly.

### Next Recommended Phase
- **Phase 3B:** Configure live Supabase project keys for end-to-end online verification, then implement multi-role selection/onboarding and Digital Farm Profile management screens.

---

## Phase 3B: Multi-Role User Profiles (2026-12-23)

### Implemented Multi-Role & Profile Architecture
- Upgraded SQLite schema from v1 to v2 via idempotent, non-destructive `ALTER TABLE` migrations (`DatabaseMigrator._migrateV1ToV2`), adding common profile fields (`photo_path`, `state`, `district`, `village_or_city`, `profile_completed`, `role_onboarding_completed`), `user_roles.verification_status` (`unverified` default), role-specific fields across all 7 role tables, and `user_preferences.active_role_id` / `notifications_enabled`.
- Implemented all 7 role-specific models (`FarmerProfile`, `WorkerProfile`, `BuyerProfile`, `SellerProfile`, `EquipmentProviderProfile`, `ColdStorageProviderProfile`, `ExpertProfile`) and `SqliteRoleProfileRepository`.
- Added `LocalProfilePhotoStorage` (`image_picker ^1.2.4`) storing photos inside application-controlled `<appDocuments>/profile_photos/`.
- Built `ProfileController` and full UI suite: `RoleSelectionScreen`, `ProfileSetupScreen`, `EditProfileScreen`, `MyProfileScreen`, `ManageRolesScreen`, `SettingsScreen`, `RoleProfileFormScreen`, and `AuthenticatedLandingScreen`.
- Wired onboarding flow (`Auth → RoleSelection → ProfileSetup → AuthenticatedLanding`), returning-user onboarding bypass, and live `ThemeMode`/`Locale` preference binding (`en`, `hi`, `mr` preview; `light`, `dark`, `system`).
- Added Phase 3B automated tests (22/22 total tests passing) and created `docs/ROLE_MANAGEMENT.md`.
- **Phase 3 Status:** Partially complete pending live Supabase `--dart-define` end-to-end online auth verification.

### Next Recommended Phase
- **Phase 4:** Digital Farm Profile & Plot Management UI, Crop Management, Daily Task Manager, and Role-Specific Dashboards.

---

## Phase 4: Main UI and Navigation (2026-12-23)

### Implemented Main Application Shell & Navigation
- Built `MainShellScreen` with 5 state-preserving `IndexedStack` tabs (`Home`, `My Farm`, prominent central `KRISHI AI`, `Marketplace`, `More`).
- Built role-aware `HomeDashboardTab` featuring personalized greeting, profile photo avatar, active role switcher, online/offline indicator, weather overview card (honest unconnected state), `KRISHI AI` companion card, real SQLite Farm/Plot/Crop/Task/Activity summaries, and 15 Quick Services cards.
- Built `MyFarmTab`, `FarmFormScreen`, and `FarmDetailScreen` backed by real `SqliteFarmRepository` and `SqlitePlotRepository` (list, add, edit, delete farms, and add land plots).
- Built `KrishiAiTab` with lightweight animated `KrishiRobotAvatar`, chat UI, mic/voice feedback, suggested questions, 6 specialized agent capability cards, real SQLite `AgentActivity` log, and `AiCompanionGateway` interface for Archana.
- Built `MarketplaceTab` (5 categories) and `MoreTab` (profile, roles, settings, teammate modules, About, Logout) with reusable `ModulePlaceholderScreen` integration entry points for Archana and Gauri.
- Verified `flutter analyze` (0 issues), `flutter test` (24/24 passing), and live hot-restart on physical Android phone `SM M176B` (`RZGL42EA4AR`) with Supabase `--dart-define`.

---

## Phase 5: Digital Farm Profile and Crop Management (2026-12-23)

### Implemented Digital Farm Profile, Crop & Task Management
- Upgraded SQLite schema from v2 to v3 (`DatabaseMigrator._migrateV2ToV3`) using non-destructive `ALTER TABLE` additions across `farms`, `farm_plots`, `soil_profiles`, `irrigation_profiles`, `crop_records`, `crop_growth_records`, `crop_disease_records`, `harvest_records`, and `farming_tasks`.
- Created `AreaConverter` supporting `acre`, `hectare`, `sqm`, and `guntha` conversions and enforcing combined non-archived plot area <= total farm area inside `SqlitePlotRepository`.
- Implemented `SqliteSoilAndWaterRepository` (`SoilProfile`, `WaterSource`, `IrrigationProfile`) with pH/moisture validation, farm ownership checks, and atomic sync queue writes.
- Extended `SqliteCropRepository` with `CropGrowthRecord` and `HarvestRecord` CRUD, date validation (`expectedHarvestDate >= sowingDate`), and harvest breakdown validation (`marketable + recoverableWaste + unusableWaste <= quantityKg`).
- Implemented UI-independent `FarmContextService` (`DigitalFarmContextBundle`) populating `AgentContext` (`FarmContext`, `CropContext`, `FinancialContext`, `ResourceContext`) and explicit `missingDataFields` for Archana's Master AI Orchestrator.
- Built full Phase 5 UI: upgraded `MyFarmTab`, `FarmFormScreen`, `FarmDetailScreen`, `SoilProfileScreen`, `WaterIrrigationScreen`, `MyCropsScreen`, `CropFormScreen`, `CropDetailScreen` (Overview, Growth Timeline, Disease/Treatment with `farmer_reported` distinction, Harvest), and `FarmingTasksScreen` (Today, Upcoming, Overdue, Completed, Archived), plus `QuickServicesSection` links.
- Added comprehensive Phase 5 unit & persistence tests in `test/farm/phase5_farm_crop_context_test.dart`.
- Created `docs/FARM_MANAGEMENT.md`, `docs/CROP_MANAGEMENT.md`, and `docs/FARM_AGENT_CONTEXT.md`.


---

## Phase 6: Master AI Orchestrator (2026-12-23)

### Implemented Orchestrator & Tool Execution
- Built UI-independent `MasterAiOrchestrator` (`lib/agents/orchestrator/`) with `AgentRegistry` (6 domains), `DeterministicIntentRouter` (13 agricultural intents + `unknown`), `AgriculturalEventProcessor` (10 event types + deduplication), `ExecutionPlanner` (bounded steps + dependencies), `ToolRegistry`/`ToolExecutor` (10 SQLite-backed tools), `ApprovalManager`, `RecommendationConflictResolver`, and `ExecutionHistoryService`.
- Added `AgentExecutionLog`, `SqliteAgentAuditRepository`, `SqliteNotificationRepository`, and `SqliteWeatherCacheRepository` over existing SQLite v3 tables (no destructive DB changes).
- Connected `OrchestratorController`, `KrishiAiTab` (live intent/plan display + **Approve & Execute** / **Reject** workflow), and `AgentActivityHistoryScreen` in `lib/main.dart` and `MainShellScreen`.
- Verified end-to-end offline crop inspection task workflow: request → context retrieval → execution plan → user approval → real `FarmingTask` in SQLite → persisted `AgentActivity` / `AgentAction` / `AgentExecutionLog`.
- Created `docs/AGENT_ARCHITECTURE.md`, `docs/AGENT_CONTRACTS.md`, `docs/MASTER_ORCHESTRATOR.md`, `docs/AGENT_TOOL_REGISTRY.md`, and `docs/AGENT_APPROVAL_SYSTEM.md`.


---

## Phase 7: Six Specialized AI Agents (2026-12-23)

### Implemented Specialized Agents & Workflows
- Created `lib/agents/knowledge/agricultural_rules.dart` with ICAR-referenced crop suitability, rotation, and Waste-to-Wealth safety heuristics.
- Implemented all 6 specialized agents (`CropIntelligenceAgent`, `WeatherWaterAgent`, `MarketTradeAgent`, `FinanceRiskAgent`, `ResourceSustainabilityAgent`, `FarmOperationsAgent`) under `lib/agents/specialized/` and wired `createPopulatedAgentRegistry()` in `lib/main.dart`.
- Implemented multi-agent collaboration Workflows A (Weather & Crop Protection), B (Harvest to Waste-to-Wealth), and C (Personalized Daily Farming Plan), passing `WeatherCache` & `upstreamResults` cleanly.
- Updated `KrishiAiTab` with 8 suggested requests and per-agent evidence, data freshness, and disclaimer rendering.
- Created all 9 Phase 7 documentation files (`SPECIALIZED_AGENTS.md`, `CROP_INTELLIGENCE_AGENT.md`, `WEATHER_WATER_AGENT.md`, `MARKET_TRADE_AGENT.md`, `FINANCE_RISK_AGENT.md`, `RESOURCE_SUSTAINABILITY_AGENT.md`, `FARM_OPERATIONS_AGENT.md`, `MULTI_AGENT_WORKFLOWS.md`, `AGRICULTURAL_RULE_SOURCES.md`).


---

## Phase 8: Machine Learning & Personalized Prediction Engine (2026-12-23)

### Implemented ML Models, Inference & Hybrid Agent Integration
- Created `ml/` reproducible training & evaluation workspace (`requirements.txt`, `README.md`, `train_crop_recommendation.py`, `train_disease_model.py`).
- Trained 25-tree Gini Random Forest (`Crop_recommendation.csv`, 2,200 samples, 22 crops) via pure-NumPy CART achieving **99.77% test accuracy** and **0.9977 macro F1**, exported to `assets/models/crop_recommendation/rf_model.json` (177.3 KB) with 100% Python-to-Dart consistency verified on 25 held-out test vectors.
- Integrated evaluated Apache-2.0 PlantVillage TFLite model (`assets/models/disease/plant_disease_model.tflite`, 11.04 MB, 38 classes, 224x224 RGB `[0,1]`) after diagnosing Windows Application Control (`WinError 4551`) blocking local TensorFlow/Scikit-learn `.pyd` DLLs.
- Built `lib/core/ml/` (`DiseaseImagePreprocessor`, `DiseaseTfliteService`, `CropRfInferenceService`, `PersonalizedPredictionEngine`), `CropDiseaseDetectionScreen`, and `CropRecommendationScreen`.
- Integrated ML results into `CropIntelligenceAgent`, `MasterAiOrchestrator`, `OrchestratorController`, `QuickServicesSection`, `KrishiAiTab`, and SQLite `CropDiseaseRecord` (`ml_screening_unverified`).
- Created all 7 Phase 8 documentation files (`ML_ARCHITECTURE.md`, `ML_DATASETS.md`, `DISEASE_DETECTION_MODEL.md`, `CROP_RECOMMENDATION_MODEL.md`, `MODEL_EVALUATION.md`, `OFFLINE_ML_INFERENCE.md`, `PERSONALIZED_PREDICTION_ENGINE.md`).


---

## Phase 9: Marketplaces, Waste-to-Wealth & Dedicated Services (2026-12-23)

- Upgraded SQLite schema to v4 (`DatabaseMigrator._migrateV3ToV4`) for Waste-to-Wealth and Produce Marketplace fields.
- Implemented `SqliteMarketplaceRepository` and `SqliteServicesRepository` with owner isolation and atomic `SyncQueueItem` writes.
- Connected `MarketTradeAgent` to `SqliteMarketplaceRepository`, added 6 marketplace tools to `ToolRegistry`, and wired the end-to-end **Waste-to-Wealth** orchestrator workflow (`Harvest -> Agents -> Approval -> SQLite WasteListing`).
- Built `WasteMarketplaceScreen`, `ProduceMarketplaceScreen`, `FinanceLoansScreen`, `EquipmentAndStorageScreen`, `SchemesAndInsuranceScreen`, `SustainabilityDashboardScreen`, and `MandiAndKnowledgeScreen`, wired into `MarketplaceTab` and `MoreTab`.
- Created all 10 Phase 9 documentation files.


---

## Phase 10: Interactive AI Robot, Multilingual Chatbot & Voice Assistance (2026-12-23)

- Built state-driven `KrishiRobotAvatar` (`CustomPainter`, 11 states, reduced-motion aware).
- Integrated `speech_to_text ^7.5.0` and `flutter_tts ^4.2.5` via `KrishiVoiceController` (`en-IN`, `hi-IN`, `mr-IN`) + Android `RECORD_AUDIO` & speech/TTS `<queries>`.
- Added `AppStrings` (English, Hindi, Marathi) and Hindi/Marathi keywords in `DeterministicIntentRouter`.
- Added `DailyBriefingGenerator` and wired voice/robot controls into `KrishiAiTab`, `MainShellScreen`, and `HomeDashboardTab`.

---

## Phase 11: Live APIs, Cloud Synchronization & Proactive Agent Automation (2026-12-23)

- Created version-controlled Supabase PostgreSQL cloud schema & RLS migration `supabase/migrations/202612230001_phase11_cloud_schema_and_rls.sql` covering user profiles/roles, digital farm/crop/task/finance tables, cross-account marketplaces, and community (pending execution by project owner in Supabase SQL Editor).
- Upgraded SQLite schema from v4 to v5 (`DatabaseMigrator._migrateV4ToV5`) adding `community_posts` and `community_comments`.
- Implemented `SyncEngine`, `RemoteSyncAdapter`, `SupabaseRemoteSyncAdapter`, and `SyncStatusScreen` with dependency-ordered pushing, `owner_id` isolation, bounded retries, and conflict detection on critical transactional tables.
- Implemented `OpenMeteoWeatherProvider` (`WeatherDataProvider`) with SQLite `weather_cache` persistence, offline fallback, `WeatherWaterAgent` injection, and live/cached `_LiveWeatherCard` on `HomeDashboardTab`.
- Implemented `DataGovMandiPriceProvider` (`MandiPriceProvider`) with explicit `DATA_GOV_API_KEY` handling (never fabricating market prices).
- Implemented `ProactiveMonitorService` + `NotificationsScreen` (deduplicated alerts for overdue tasks, approaching harvests <= 7 days, and heavy rainfall >= 10 mm) wired to `HomeDashboardTab` and `MoreTab`.
- Implemented `SqliteCommunityRepository` and `CommunityScreen` with local-first CRUD, comments, reporting, and `Local Draft (Pending Cloud Sync)` indicators.
- Verified `flutter analyze` (0 issues) and `flutter test` (52/52 passing).
- Created Phase 11 docs: `SUPABASE_CLOUD_SCHEMA.md`, `ROW_LEVEL_SECURITY.md`, `SYNC_ENGINE.md`, `LIVE_WEATHER_INTEGRATION.md`, `LIVE_MANDI_INTEGRATION.md`, `PROACTIVE_AUTOMATION.md`, and `COMMUNITY_MODULE.md`.

---

## Phase 12: Final Integration, Feature Audit & Release APK (2026-12-23)

- Audited all 28 planned features and Git branches (`feature/app-ui`, `main`).
- Wired remaining real Phase 5–11 screens (`WasteMarketplaceScreen`, `MandiAndKnowledgeScreen`, `WaterIrrigationScreen`, `FinanceLoansScreen`, `EquipmentAndStorageScreen`, `SchemesAndInsuranceScreen`, `CommunityScreen`, `SustainabilityDashboardScreen`, `AgentActivityHistoryScreen`, `FarmingTasksScreen`) into `QuickServicesSection`, `HomeDashboardTab`, and `MainShellScreen`.
- Verified live Supabase cloud schema status: `supabase/migrations/202612230001_phase11_cloud_schema_and_rls.sql` has not yet been executed in Supabase SQL Editor (`PGRST205` on `public.farms`).
- Verified `flutter analyze` (0 issues) and `flutter test` (52/52 passing).
- Created `docs/FINAL_FEATURE_AUDIT.md` and `docs/HACKATHON_DEMO_GUIDE.md`.

---

## Final UI/UX Redesign & Feature Restructuring (2026-12-24)

- Implemented centralized design tokens (`lib/core/theme/design_tokens.dart`) and updated `AppTheme` (`#16A34A` Primary Green, `#EAF9EF` Light Mint, `#F7F9F8` Background, `#FFFFFF` Cards, `#17251D` / `#718078` Text, `#E6ECE8` Borders, plus dark mode parity).
- Created `AppFeatureRegistry` (`lib/app/navigation/feature_registry.dart`) enforcing 5 primary tabs (`Home`, `My Farm`, `Community`, `Market`, `More`), 6 Farmer Home `Farm Essentials` cards, and zero duplicate primary features.
- Redesigned `HomeDashboardTab` (Profile Header with unread bell -> `IllustratedWeatherCard` with CustomPainter landscape + `WeatherForecastScreen` -> 6-card `FarmEssentialsGrid` in exact 2x3 order).
- Added `FloatingKrishiAiButton` (`"Ask KRISHI AI"`) across all 5 tabs opening `KrishiAiTab`.
- Consolidated `MyFarmTab`, `CommunityScreen`, `MarketplaceTab` (including `My Transactions`), `MoreTab`, `MyCropsScreen` (`Crop Advisor`), `WasteMarketplaceScreen` (`Waste to Value`), and created `KnowledgeHubScreen` (6 categories + search).
- Created `FINAL_NAVIGATION_ARCHITECTURE.md`, `FEATURE_CONSOLIDATION_MAP.md`, `UI_DESIGN_SYSTEM.md`, `KNOWLEDGE_HUB.md`, and `PROACTIVE_NOTIFICATION_MATRIX.md`.

---

## Phase B & Phase C: Core Repairs, Ollama + FastAPI Llama Bridge & 5 Workflows (2026-12-24)

- Reconciled Phase A audit counts (`16` locally verified, `19` partially working, `1` external dependency blocked, `3` not yet verified = `39` total) in `docs/GROUND_REALITY_AUDIT.md`.
- Repaired `Buyer Requirements` tab focus (`ProduceMarketplaceScreen.initialTabIndex`) and implemented genuine `WorkerHiringScreen` (`lib/features/marketplace/presentation/screens/worker_hiring_screen.dart`) backed by SQLite `worker_profiles` + `marketplace_requests`.
- Installed Ollama `0.40.25` with `OLLAMA_MODELS=C:\Users\darsh\.ollama\models` and pulled `llama3.2:3b` (2.0 GB).
- Implemented authenticated FastAPI bridge (`backend/app/main.py`, `/health`, `/ai/understand`, `/ai/synthesize`, allowlist validation, `4/4` pytest passing).
- Implemented `LlamaGatewayService`, `ConversationSessionMemory`, `AiNavigationService`, `get_live_weather_forecast` & `read_monthly_expenses` tools, and wired the 5 end-to-end workflows + offline fallback into `MasterAiOrchestrator` and `KrishiVoiceOverlaySheet` (`flutter analyze`: 0 issues; `flutter test`: 58/58 passing).

---

## Goal-Driven Autonomous Multi-Agent Upgrade (KRISHI-LLM) (2026-12-24)

- Added `backend/app/schemas/goal.py`, `backend/app/services/goal_planner_service.py`, and authenticated `POST /ai/plan_goal` + `POST /ai/replan_goal` routes in `backend/app/routes/chat.py`, supporting general agricultural Q&A (`is_general_question: true`), 1–4 dependency-ordered steps, allowlisted agents/tools/routes, and farmer-friendly language without technical jargon.
- Extended `ConversationSessionMemory` (`lib/agents/orchestrator/conversation_memory.dart`) with owner-scoped `factsFor(ownerId)` and `saveFarmerFact(ownerId, fact)`.
- Extended `LlamaGatewayService` (`lib/agents/llm/llama_gateway_service.dart`) with `GoalStepProposal`, `GoalPlanResult`, `planGoal(...)`, and `replanGoal(...)`.
- Upgraded `MasterAiOrchestrator._handleViaLlama` (`lib/agents/orchestrator/master_ai_orchestrator.dart`) to run the goal-driven lifecycle (objective understanding -> farmer memory & farm context retrieval -> general Q&A / allowlisted navigation / dependency-ordered multi-step tool execution -> bounded 1x replanning on tool failure -> `ApprovalManager` confirmation gating -> grounded synthesis), keeping `DeterministicIntentRouter` as the offline fallback.
- Verified backend `pytest` (`5/5` passing), `flutter analyze` (`0` issues), `flutter test` (`58/58` passing), and live `llama3.2:3b` `/ai/plan_goal` smoke tests for both general agricultural Q&A (`24,263 ms`) and 4-step weather/irrigation planning (`21,810 ms`).
- Physical device check: `flutter devices` reported `Device RZGL42EA4AR is not authorized` (USB debugging authorization dialog pending on device).

---

## Dynamic External Integrations (Mandi AGMARKNET, YouTube Data API v3, Dynamic Schemes) (2026-12-24)

- **Backend Integration Proxy (`backend/app/routes/integrations.py`, `backend/app/config.py`, `backend/.env.example`):** Added Bearer-authenticated `GET /integrations/mandi`, `GET /integrations/youtube/search`, and `GET /integrations/schemes` with TTL caching, YouTube daily quota budgeting, and `DATA_GOV_API_KEY` / `YOUTUBE_API_KEY` kept strictly in `backend/.env` (excluded from Git and Android APK).
- **SQLite v6 & Models (`lib/core/database/`, `lib/data/models/service_models.dart`, `lib/data/repositories/sqlite_services_repository.dart`):** Upgraded schema to v6, adding normalized `mandi_price_cache` columns (`variety`, `grade`, `district`, `reported_date`), `mandi_price_alerts`, `youtube_video_cache`, and normalized `government_schemes` metadata; added strict `computeMandiPriceChangePct` (only computes % change when exact commodity, market, variety, grade, and unit match).
- **Home Mandi Ticker & Screens (`lib/features/home/presentation/widgets/home_mandi_ticker.dart`, `lib/features/services/presentation/screens/services_hub_screens.dart`, `lib/features/services/presentation/screens/knowledge_hub_screen.dart`):** Placed compact financial-style moving `HomeMandiTicker` between `IllustratedWeatherCard` and `FarmEssentialsGrid` with touch/visibility/reduced-motion/button pause controls, `View All`, and tap-to-filter; upgraded `MandiAndKnowledgeScreen`, `SchemesAndInsuranceScreen` (profile eligibility classification + daily check), and `KnowledgeHubScreen` (`Farming Videos` YouTube metadata).
- **AI Tooling (`lib/agents/orchestrator/tool_registry.dart`, `backend/app/services/response_validation_service.py`, `lib/app/navigation/ai_navigation_service.dart`):** Registered 12 validated tools (`get_mandi_prices`, `compare_mandi_prices`, `get_price_history`, `get_relevant_markets`, `create_price_alert`, `search_farming_videos`, `recommend_learning_content`, `search_government_schemes`, `get_scheme_details`, `check_scheme_eligibility`, `get_scheme_updates`, `get_scheme_application_requirements`) and `mandi_prices` / `government_schemes` navigation.
- **Verification & Blockers:** `pytest` (`7/7`), `flutter analyze` (`0` issues), `flutter test` (`63/63`), and live `GET /integrations/schemes?state=Maharashtra` (`schemes=5`, `pib_live=False` due to PIB RSS timeout/format during `httpx` probe) passed. Live AGMARKNET mandi retrieval (`DATA_GOV_API_KEY`) and live YouTube search (`YOUTUBE_API_KEY`) await API keys in `backend/.env`; physical Android device `RZGL42EA4AR` remains `unauthorized`.

---

## Autonomous Multi-Agent Intelligence, RAG & Baseline Evaluation (2026-12-24)

- **Keyless Official Integrations:** Added Data.gov.in official public sample-key AGMARKNET retrieval (`GET /integrations/mandi`, verified live with `24/12/2026` records) + `MandiCsvParser` manual CSV import, and YouTube official agricultural channel RSS + oEmbed catalogue (`ICAR`, `FAO`, `DD Kisan`, `MPKV Rahuri`, `Agrowon`, verified live across `en`/`hi`/`mr`).
- **Master Orchestrator Upgrades (`lib/agents/orchestrator/master_ai_orchestrator.dart`, `conversation_memory.dart`):** Added SQLite-backed farmer/mission memory hydration (`hydrateFromRepository`), strict dependency-based step execution, dynamic delegation to specialized `KrishivedaAgent.evaluate` + `ConflictResolver`, and generalized `ApprovalManager` gating for all consequential tools (`create_farming_task`, `update_farming_task`, `create_waste_listing_draft`, `create_produce_listing_draft`, `create_price_alert`, `hire_farm_worker`, `send_marketplace_inquiry`).
- **Operational Tools (`lib/agents/orchestrator/tool_registry.dart`, `backend/app/services/response_validation_service.py`):** Added `find_available_workers`, `hire_farm_worker`, `match_buyers_for_produce`, `check_equipment_availability`, and `send_marketplace_inquiry`.
- **Agricultural RAG & Baseline Eval (`backend/data/agri_rag_corpus.json`, `backend/app/services/rag_service.py`, `ml/evaluation/llama_baseline_eval_dataset.json`, `ml/evaluation/run_llama_baseline_eval.py`):** Added verified ICAR/KVK/PMFBY/AGMARKNET RAG grounding to `GoalPlannerService` and ran 5-case live `llama3.2:3b` baseline evaluation (no fine-tuning started).
- **Verification:** `pytest` (`7/7`), `flutter analyze` (`0` issues), `flutter test` (`65/65`), `adb reverse tcp:8000 tcp:8000` on authorized `RZGL42EA4AR`, and live Crop Loss Recovery `/ai/plan_goal` verification all passed.
