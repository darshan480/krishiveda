# KRISHIVEDA — Testing Checklist

## Phase 1: Project Foundation Checks

- [x] Flutter SDK, Dart SDK, Android SDK, and JDK verified via `flutter doctor -v`
- [x] Android package ID configured as `com.krishiveda.app` in `build.gradle.kts` and `MainActivity.kt`
- [x] App display name configured as `KRISHIVEDA` in `AndroidManifest.xml`
- [x] Modular directories created for `core/`, `agents/`, `features/`, `data/`, `shared/`, and `backend/`
- [x] Dependency resolution (`flutter pub get`) passes
- [x] Static analysis (`flutter analyze`) passes with zero issues
- [x] Widget smoke tests (`flutter test`) pass for launch screen content and dark mode
- [x] Debug Android APK build (`flutter build apk --debug`) verified
- [x] Live application launch verified via `flutter run` on Android emulator (`emulator-5554` / `Medium_Phone_API_36.1`)

## Phase 2: Local Database & Shared Data Models Checks

- [x] SQLite database initializes with `PRAGMA foreign_keys = ON` and all 46 tables created
- [x] Foreign key enforcement blocks orphan child records
- [x] Transaction rollback leaves database and sync queue unchanged
- [x] Data persists across closing and reopening SQLite database file
- [x] Model UTC serialization/deserialization, `copyWith`, and input validation verified
- [x] Multi-role users, multiple farms/plots, crop/disease/treatment, paise finance, tasks, and agent activity CRUD verified
- [x] Record ownership isolation verified across separate users
- [x] Synchronization queue atomic enqueue, retry/error tracking, conflict, synced, and purge operations verified
- [x] `flutter analyze` passes with zero issues
- [x] All 11 automated tests (`flutter test`) pass
- [x] Live launch on Android emulator (`emulator-5554`) verified (`krishiveda.db` created and initialized)

## Phase 3A: Authentication Foundation Checks

- [x] Email, password, confirm password, full name, and optional phone validation tested
- [x] Auth state transitions (sign-in, awaitingEmailVerification, offline restore, sessionExpired, error, sign-out) tested with mock `AuthService`
- [x] Local SQLite user creation, duplicate prevention, and `UserPreferences` sync verified
- [x] Account switching ownership isolation verified (`owner_id` scoped)
- [x] Offline restriction verified for sensitive operations (password update requires online session)
- [x] Splash → Welcome → Login empty-form validation widget test verified
- [x] `flutter analyze` passes with zero issues
- [x] All 19 automated tests (`flutter test`) pass (11 Phase 1–2 + 8 Phase 3A)
- [x] Live Android launch verified via `flutter run -d emulator-5554` (SQLite initialized + honest Supabase unconfigured state)
- [ ] Live Supabase online auth verification (pending user-supplied `--dart-define` Supabase free-tier credentials)

## Phase 3B: Multi-Role User Profiles Checks

- [x] SQLite v1 -> v2 schema migration and persistence across reopen verified
- [x] All 7 ecosystem roles assignable simultaneously with `unverified` default status
- [x] All 7 role-specific profile models & `SqliteRoleProfileRepository` verified
- [x] Role switching, safe role removal (>= 1 role enforced), and sync queue recording verified
- [x] User preferences (`en`/`hi`/`mr`, `light`/`dark`/`system`, `activeRoleId`, `notificationsEnabled`) persisted
- [x] Onboarding flow (`RoleSelection -> ProfileSetup -> Landing`) and returning-user bypass verified
- [x] Offline profile access & `owner_id` isolation verified
- [x] `flutter analyze` passes with zero issues and 22/22 `flutter test` cases pass

## Phase 4: Main UI and Navigation Checks

- [x] 5-tab `MainShellScreen` (`Home`, `My Farm`, `KRISHI AI`, `Marketplace`, `More`) preserves tab state
- [x] Role-aware Farmer Dashboard displays real SQLite Farm/Plot/Crop/Task/AgentActivity counts and honest empty states
- [x] Real SQLite Farm & Plot CRUD (`createFarm`, `updateFarm`, `deleteFarm`, `createPlot`) verified
- [x] `KRISHI AI`, `Marketplace`, and `More` tabs expose honest teammate integration entry points without fake data
- [x] `flutter analyze` passes with zero issues and 24/24 `flutter test` cases pass
- [x] Hot-restarted on physical Android phone (`SM M176B` / `RZGL42EA4AR`) with active `flutter run` session

## Phase 5: Digital Farm Profile & Crop Management Checks

- [x] SQLite v2 -> v3 non-destructive migration verified
- [x] `AreaConverter` unit conversions (`acre`, `hectare`, `sqm`, `guntha`) and plot area <= farm area validation verified
- [x] Multiple farms, plots, soil pH/moisture validation, water sources, and irrigation profiles persist across DB reopen
- [x] Crop CRUD, date validation, growth timeline, farmer-reported disease/treatment, and harvest breakdown validation verified
- [x] Farming task lifecycle (`pending`, `completed`, `rescheduled`, `archived`) verified
- [x] Record ownership isolation (`owner_id` scoped) and atomic `SyncQueueItem` generation verified
- [x] `FarmContextService` structured `AgentContext` generation and `missingDataFields` reporting verified
- [x] `flutter analyze` passes with zero issues and all automated tests (`flutter test`) pass

## Future Phase Verification Gates

- [ ] Phase 4 Live Supabase Auth Manual Walkthrough: Complete end-to-end registration/login on phone if not already finished
- [ ] Phase 5: Archana's AI orchestrator/TFLite integration, Gauri's marketplace/sync integration, full multilingual ARB translations, and release APK build
- [ ] Phase 4: Waste-to-Wealth matching, stale-cache indicators, user confirmation dialogs on financial/marketplace actions
- [ ] Phase 5: End-to-end Android APK install & offline flight-mode verification (>= 50% offline features operational)


## Phase 6: Master AI Orchestrator Checks

- [x] `AgentRegistry` registers all 6 agent domains with capability lookup and unavailable-agent handling
- [x] `DeterministicIntentRouter` classifies 13 agricultural intents (including multi-intent) and returns `unknown` safely
- [x] `MasterAiOrchestrator` integrates `FarmContextService.buildContext` and handles missing farm data without fabricating tasks
- [x] `ExecutionPlanner` generates bounded, dependency-ordered plans with lifecycle states
- [x] `ToolRegistry` & `ToolExecutor` validate ownership, block unapproved consequential tools, and return explicit unavailable results
- [x] End-to-end offline crop inspection task workflow creates real `FarmingTask` in SQLite upon user approval
- [x] Simulated multi-agent rainfall coordination (`Weather -> Crop -> Operations`), conflict resolution, duplicate event prevention, rejection, and error recovery verified
- [x] `AgentActivity`, `AgentRecommendation`, `AgentAction`, and `AgentExecutionLog` persist across DB reopen
- [x] `flutter analyze` passes with zero issues and all automated tests (`flutter test`) pass


## Phase 7: Six Specialized AI Agents Checks

- [x] All 6 specialized agents registered with `isImplemented: true` in `createPopulatedAgentRegistry()`
- [x] `CropIntelligenceAgent`: crop suitability, rotation, non-diagnostic disease risk, growth & harvest planning verified
- [x] `WeatherWaterAgent`: rainfall postponement (`requiresUserApproval: true`) and stale weather handling verified
- [x] `MarketTradeAgent`: transparent buyer matching and honest unavailable repository handling verified
- [x] `FinanceRiskAgent`: integer-paise profit/loss & zero/non-zero EMI calculation verified
- [x] `ResourceSustainabilityAgent`: Waste-to-Wealth pathways, gross revenue vs profit, and unsafe contaminated waste rejection verified
- [x] `FarmOperationsAgent`: duplicate task prevention, approval-gated SQLite task creation, and activity persistence verified
- [x] Multi-agent Workflows A, B, and C, missing-data handling, offline execution, and ownership isolation verified
- [x] `flutter analyze` passes with zero issues and all automated tests (`flutter test`) pass


## Phase 8: Machine Learning & Personalized Prediction Engine Checks

- [x] Image preprocessing (`224x224x3` float32 `[0,1]`) and invalid image rejection verified
- [x] TFLite disease output parsing, low-confidence (`< 0.55`), uncertain (`< 0.40`), and healthy class handling verified
- [x] Crop Random Forest `rf_model.json` (22 crops) matches Python held-out predictions 25/25 (100%)
- [x] Missing-input fallback to rule-based `CropIntelligenceAgent` and invalid pH/humidity rejection verified
- [x] Multi-agent Disease Detection Workflow (`ML -> Crop Intelligence -> Weather -> Farm Operations -> Approval -> SQLite Task`) verified
- [x] `CropDiseaseRecord` persistence (`ml_screening_unverified`) and `owner_id` isolation verified
- [x] `flutter analyze` passes with zero issues and all automated tests (`flutter test`) pass


## Phase 9: Marketplaces, Waste-to-Wealth & Dedicated Services Checks

- [x] Waste listing CRUD, search, category/status filters, and contamination validation verified
- [x] Produce listing CRUD, buyer requirements, and buyer-seller matching verified
- [x] `MarketplaceRequest` valid & invalid lifecycle transitions (`pending -> accepted -> completed`) verified
- [x] Equipment & Cold Storage listings + location filtering verified
- [x] Loan creation, payment recording, 0%/reducing EMI math, and Sustainability metrics verified
- [x] Ownership isolation, offline persistence across DB reopen, and atomic sync queue writes verified
- [x] End-to-end Multi-Agent Waste-to-Wealth workflow (`Harvest -> Agents -> Approval -> SQLite WasteListing`) verified
- [x] `flutter analyze` passes with zero issues and all automated tests (`flutter test`) pass


## Phase 10: AI Robot, Voice & Multilingual Checks

- [x] `KrishiRobotAvatar` renders all 11 states and respects `disableAnimations`
- [x] `KrishiVoiceController` handles STT (`en-IN`, `hi-IN`, `mr-IN`), TTS playback, unavailable engine/language packs, and robot state sync
- [x] `AppStrings` (`en`, `hi`, `mr`), Hindi/Marathi `DeterministicIntentRouter`, and `DailyBriefingGenerator` verified
- [x] `flutter analyze` passes with zero issues and all automated tests (`flutter test`) pass
