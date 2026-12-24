# KRISHIVEDA — Authentication Design (Phase 3A)

## 1. Architecture Overview

Phase 3A implements a modular, offline-aware authentication layer backed by **Supabase Auth (free tier)** and **hardware-backed secure storage** (`flutter_secure_storage`), integrated with the existing Phase 2 SQLite user records (`users`, `user_roles`, `user_preferences`).

```text
+-------------------------------------------------------------------+
|  Auth Screens (Splash, Welcome, Login, Register, Forgot, Verify)  |
|  Protected Routes -> AuthenticationGuard                          |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|  AuthController (ChangeNotifier)                                  |
|  - AuthState lifecycle (initializing, unauthenticated,            |
|    awaitingEmailVerification, authenticatedOnline,                |
|    authenticatedOffline, sessionExpired, error)                   |
+---------------------------------+---------------------------------+
                                  |
                                  v
+-------------------------------------------------------------------+
|  AuthRepository                                                   |
|  - Coordinates remote AuthService + local SessionManager          |
|  - Syncs UserModel, UserRoleAssignment, UserPreferences in SQLite |
+-------------------+---------------------------+-------------------+
                    |                           |
                    v                           v
      +-----------------------+     +---------------------------+
      |  SupabaseAuthService  |     | SecureStorageSessionMgr   |
      |  (Free Tier, --dart-  |     | (Non-password metadata &  |
      |   define config)      |     |  UTC expiry only)         |
      +-----------------------+     +---------------------------+
```

## 2. Core Components

- [supabase_config.dart](file:///d:/KRISHIVEDA/lib/core/config/supabase_config.dart): Reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` (or `SUPABASE_PUBLISHABLE_KEY`) from `--dart-define`. Never embeds service-role keys.
- [auth_state.dart](file:///d:/KRISHIVEDA/lib/features/auth/domain/auth_state.dart): `AuthStatus`, `AuthUser`, `AuthSession`, `AuthState`.
- [auth_service.dart](file:///d:/KRISHIVEDA/lib/features/auth/domain/auth_service.dart): Provider-agnostic `AuthService` contract.
- [supabase_auth_service.dart](file:///d:/KRISHIVEDA/lib/features/auth/data/supabase_auth_service.dart): Real Supabase Auth integration. Throws `AuthErrorCode.notConfigured` honestly when credentials are missing (never fakes auth).
- [secure_session_manager.dart](file:///d:/KRISHIVEDA/lib/features/auth/data/secure_session_manager.dart): `SessionManager` storing non-password session metadata (`user_id`, `email`, `email_verified`, `full_name`, `phone`, `primary_role`, `verified_at_utc`, `expires_at_utc`).
- [auth_repository.dart](file:///d:/KRISHIVEDA/lib/features/auth/data/auth_repository.dart): Session restoration, offline grace period (`14 days`), ownership isolation on account switch, and SQLite identity sync.
- [auth_controller.dart](file:///d:/KRISHIVEDA/lib/features/auth/presentation/auth_controller.dart): UI state management, validation errors, loading flags, and sign-out.
- [authentication_guard.dart](file:///d:/KRISHIVEDA/lib/features/auth/presentation/authentication_guard.dart): Protects `/home` and redirects unauthorized users cleanly without navigation loops.

## 3. Offline Session & Security Guarantees

1. **No Plaintext Passwords:** Neither SQLite nor `SessionManager` stores passwords.
2. **No Offline Registration Bypass:** First-time registration requires an active online Supabase Auth connection.
3. **Distinguished States:** UI clearly distinguishes `Online Session` from `Offline Session`.
4. **Ownership Isolation:** All SQLite data remains scoped by `owner_id`. Switching accounts clears the previous active session snapshot without exposing the prior user's records.
5. **Sensitive Operations Online-Only:** Operations such as password updates require `AuthStatus.authenticatedOnline`.
6. **Zero Paid Services:** Email/password auth only; optional phone number is profile metadata with no paid SMS OTP.
