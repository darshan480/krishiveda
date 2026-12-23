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

## Future Phase Verification Gates

- [ ] Phase 3 Live Supabase Gate: Verify registration, login, verification, and logout against a live Supabase free-tier project
- [ ] Phase 4: Digital Farm Profile UI, crop management, task manager, TFLite disease detection, WorkManager background task tests
- [ ] Phase 4: Waste-to-Wealth matching, stale-cache indicators, user confirmation dialogs on financial/marketplace actions
- [ ] Phase 5: End-to-end Android APK install & offline flight-mode verification (>= 50% offline features operational)
