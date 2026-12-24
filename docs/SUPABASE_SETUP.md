# KRISHIVEDA — Supabase Setup Guide (Free Tier)

KRISHIVEDA uses **Supabase Auth** (free tier) for email/password authentication. Phase 3A does **not** require cloud database synchronization yet.

## 1. Create a Free Supabase Project

1. Go to [https://supabase.com](https://supabase.com) and create a free-tier account and project.
2. Open **Project Settings → API** in the Supabase Dashboard.
3. Copy:
   - **Project URL** (`https://<your-project-ref>.supabase.co`)
   - **Publishable / Anon Public Key** (client-safe key ONLY)

> [!CAUTION]
> **Never** copy or embed the `service_role` secret key into the Flutter application or commit keys to Git.

## 2. Configure Email Auth in Supabase

1. Navigate to **Authentication → Providers → Email**.
2. Keep **Email** enabled.
3. Optionally configure **Confirm email** as required (the app handles `awaitingEmailVerification` with resend and re-check actions).
4. Paid SMS OTP providers are **not** required.

## 3. Run KRISHIVEDA with Your Credentials

Pass your public project values at run time using `--dart-define`:

```powershell
flutter run -d emulator-5554 `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

Alternatively, `SUPABASE_PUBLISHABLE_KEY` is also accepted by `SupabaseConfig.fromEnvironment()`.

## 4. Behavior When Unconfigured

If you launch the app without `--dart-define` values:
- The app displays an honest warning banner on Welcome, Login, and Register screens.
- Live authentication requests fail explicitly with `AuthErrorCode.notConfigured`.
- No fake authentication or bypass is performed.
