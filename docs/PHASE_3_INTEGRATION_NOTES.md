# KRISHIVEDA — Phase 3 Integration Notes (Phase 3A + Phase 3B)

> **Status:** Phase 3A (Authentication Foundation) and Phase 3B (Multi-Role User Profiles) are implemented and tested locally/offline (`22/22` tests passing, `flutter analyze` 0 issues). **Live Supabase online authentication is NOT yet verified** and remains pending live `--dart-define` project credentials.

---

## 1. SQLite Schema Migration (`v1` -> `v2`)

- **Schema Version:** Bumped from `1` to `2` in [database_constants.dart](file:///d:/KRISHIVEDA/lib/core/database/database_constants.dart).
- **Non-Destructive Upgrade:** Implemented in [DatabaseMigrator._migrateV1ToV2](file:///d:/KRISHIVEDA/lib/core/database/migrations/database_migrator.dart) using idempotent `PRAGMA table_info` checks + `ALTER TABLE ... ADD COLUMN`. Existing `v1` databases upgrade in-place without losing data.
- **Columns Added in `v2`:**
  - `users`: `photo_path`, `state`, `district`, `village_or_city`, `profile_completed`, `role_onboarding_completed`
  - `user_roles`: `verification_status` (defaults to `'unverified'`)
  - `farmer_profiles`: `primary_crops`, `approx_land_area`, `land_area_unit`
  - `worker_profiles`: `experience_years`, `preferred_location`
  - `buyer_profiles`: `preferred_location`, `approx_purchase_qty`
  - `seller_profiles`: `service_locations`
  - `equipment_provider_profiles`: `is_available`
  - `cold_storage_provider_profiles`: `supported_commodities`, `facility_location`
  - `expert_profiles`: `experience_years`
  - `user_preferences`: `active_role_id`, `notifications_enabled`

---

## 2. Shared Model Changes

- [user_model.dart](file:///d:/KRISHIVEDA/lib/data/models/user_model.dart):
  - `UserModel` now includes `photoPath`, `state`, `district`, `villageOrCity`, `profileCompleted`, and `roleOnboardingCompleted`.
  - `UserRoleAssignment` includes `verificationStatus` (`RoleVerificationStatus`, defaulting to `unverified`).
  - `FarmerProfile`, `WorkerProfile`, and `BuyerProfile` updated with full Phase 3B fields, `fromMap`, and validation.
- [role_profiles.dart](file:///d:/KRISHIVEDA/lib/data/models/role_profiles.dart):
  - Added `SellerProfile`, `EquipmentProviderProfile`, `ColdStorageProviderProfile`, and `ExpertProfile` with `toMap`, `fromMap`, and `validate`.
- [user_preferences.dart](file:///d:/KRISHIVEDA/lib/data/models/user_preferences.dart):
  - Added `UserPreferences` model with `activeRoleId` and `notificationsEnabled`.

---

## 3. Repository Contract Changes

- [repository_contracts.dart](file:///d:/KRISHIVEDA/lib/data/repositories/repository_contracts.dart):
  - Extended `UserRepository` with `replaceRoles(userId, roles, {primaryRole})` and `setPrimaryRole(userId, role)`.
  - Added `RoleProfileRepository` covering all 7 role-specific profile tables.
- [sqlite_user_repository.dart](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_user_repository.dart):
  - `assignRole` / `replaceRoles` safely reactivate soft-deleted `user_roles` rows (`UNIQUE(user_id, role_id)` safe) and prevent removing the user's last remaining role.
- [sqlite_role_profile_repository.dart](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_role_profile_repository.dart):
  - Implements `owner_id`-scoped CRUD/upsert + atomic `sync_queue_items` recording for all 7 role profiles.
- [sqlite_user_preferences_repository.dart](file:///d:/KRISHIVEDA/lib/data/repositories/sqlite_user_preferences_repository.dart):
  - Persists per-user locale, theme mode, active role, notification, and voice alert preferences.

---

## 4. User Role Changes

- [user_role.dart](file:///d:/KRISHIVEDA/lib/data/models/user_role.dart):
  - Added `RoleVerificationStatus` (`unverified`, `pending`, `verified`) — self-declared roles always default to `unverified`.
  - Added concise `description` text and `UserRole.fromId` helper for all 7 ecosystem roles (`farmer`, `farm_worker`, `buyer`, `seller_supplier`, `equipment_provider`, `cold_storage_provider`, `agricultural_expert`).

---

## 5. User Preferences Changes

- Supports persistent per-user preferences for:
  - **Language:** `en` (English), `hi` (Hindi preview), `mr` (Marathi preview) — wired to `MaterialApp.locale` via `ProfileController` and [app_localizations.dart](file:///d:/KRISHIVEDA/lib/core/localization/app_localizations.dart).
  - **Theme:** `system`, `light`, `dark` — wired live to `MaterialApp.themeMode`.
  - **Active Role:** `activeRoleId` synced with `UserModel.primaryRole`.
  - **Alerts:** `notificationsEnabled` and `voiceAlertsEnabled`.

---

## 6. New Dependencies

| Package | Version | Purpose |
| :--- | :--- | :--- |
| `supabase_flutter` | `^2.18.6` | Free-tier Supabase Auth client |
| `flutter_secure_storage` | `^11.2.0` | Encrypted non-password offline session metadata |
| `image_picker` | `^1.2.4` | Selecting profile photos into app-controlled storage |

Also added `kotlin.incremental=false` in [gradle.properties](file:///d:/KRISHIVEDA/android/gradle.properties) to resolve the Windows cross-drive (`C:` Pub cache vs `D:` project) Kotlin incremental compilation failure.

---

## 7. Authentication Architecture

- **Config:** [SupabaseConfig](file:///d:/KRISHIVEDA/lib/core/config/supabase_config.dart) reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` (or `SUPABASE_PUBLISHABLE_KEY`) via `--dart-define`. Zero secrets or `service_role` keys are stored in the repository.
- **Layers:** `AuthService` / `SupabaseAuthService` -> `AuthRepository` (+ `SecureStorageSessionManager` + `SqliteUserRepository` + `SqliteUserPreferencesRepository`) -> `AuthController` -> `AuthenticationGuard`.
- **Navigation Flow:** `SplashScreen` -> `Welcome / Login / Register / ForgotPassword / EmailVerification` -> `RoleSelectionScreen` -> `ProfileSetupScreen` -> `AuthenticatedLandingScreen` (returning users bypass completed onboarding).
- **Offline Continuity:** Previously online-verified sessions restore as `authenticatedOffline` within a 14-day grace window; sensitive operations (e.g., `updatePassword`) remain online-only; account switching clears the prior active session snapshot while preserving `owner_id`-isolated SQLite records.

---

## 8. Integration Instructions for Darshan & Gauri

1. **Pull & Install Dependencies:**
   ```powershell
   git checkout feature/app-ui
   git pull origin feature/app-ui
   flutter pub get
   ```
2. **Run Local Verification (Offline / Mocked Auth):**
   ```powershell
   flutter analyze
   flutter test
   ```
3. **Run with Live Supabase Auth (When Ready for Online Verification):**
   ```powershell
   flutter run -d <device-id> `
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co `
     --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
   ```
4. **Integrating Phase 4+ Features (Farms, Crops, Agents, Dashboards):**
   - Read the active user's ID from `authController.state.activeUserId` and active role from `profileController.state.activeRole`.
   - Scope **all** SQLite queries by `ownerId = activeUserId` using existing Phase 2 repositories (`FarmRepository`, `PlotRepository`, `CropRepository`, `FinanceRepository`, `TaskRepository`, `AgentActivityRepository`).
   - Wrap authenticated routes in `AuthenticationGuard` inside [app_routes.dart](file:///d:/KRISHIVEDA/lib/app/navigation/app_routes.dart).
   - Never store plaintext passwords, service-role keys, or `.env` secrets in tracked files.
