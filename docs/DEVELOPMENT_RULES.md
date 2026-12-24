# KRISHIVEDA — Mandatory Development Rules

Every contributor and AI agent working on KRISHIVEDA must strictly enforce the following rules:

1. **Zero Paid Services:** Do not use paid APIs or mandatory paid subscriptions. Keep software expenditure at ₹0.
2. **Open-Source & Free Resources:** Use legitimately available open-source models, datasets, and free services only.
3. **No Unnecessary From-Scratch Training:** Do not train unnecessary AI models from scratch when pre-trained, lightweight, or explainable approaches work.
4. **Explainable & Lightweight AI:** Use lightweight ML models, mathematical calculations, and explainable decision algorithms where appropriate.
5. **No Fake AI:** Do not create fake AI functionality or hardcoded results and claim they are working.
6. **Transparent Demo Data:** Clearly distinguish demonstration or seed data from live/real farm data in both UI and code.
7. **No Hardcoded Secrets:** Do not hardcode API keys, tokens, or credentials. Keep private credentials outside source code (`.env` / ignored config).
8. **Modular & Maintainable Code:** Maintain clean separation across `core/`, `agents/`, `data/`, `features/`, and `shared/`.
9. **Function Over Decoration:** Prioritize working, reliable functionality over purely decorative UI.
10. **Offline-First (>= 50%):** Support partially offline operation using local SQLite storage and on-device inference/computation.
11. **Stale Data Disclosure:** Clearly identify stale cached data with timestamps and offline indicators.
12. **User Approval for Consequential Actions:** Require explicit user confirmation before executing financial, marketplace, or external actions.
13. **No Guaranteed Claims:** Never present agricultural, weather, financial, or medical/disease predictions as guaranteed outcomes; include appropriate confidence/guidance disclaimers.
14. **Test Before Marking Complete:** Test every implemented module (unit, widget, or integration checks) before marking it complete.
15. **Development Build Workflow:** Use `flutter run`, hot reload, `flutter analyze`, and `flutter test` during active development phases; reserve standalone release APK generation for the final deployment phase.
16. **Minimal Dependencies:** Do not unnecessarily introduce complex frameworks or unstable packages; verify version compatibility before installing.
17. **Preserve Working Code:** Protect existing passing features during incremental edits.
18. **Continuous Documentation:** Keep `docs/PROGRESS_LOG.md`, `docs/FEATURE_TRACKER.md`, and `docs/TESTING_CHECKLIST.md` accurate after every milestone.


---

## Supabase Run Configuration Rule (Permanent)

- **Never launch `flutter run` without Supabase `--dart-define` configuration.**
- Store local credentials in `.env.local` (excluded from Git via `.env.*` in `.gitignore`) using `.env.example` as the template.
- Always launch Android development builds via `powershell -ExecutionPolicy Bypass -File scripts/run_android.ps1` (or equivalent `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`) so `SupabaseConfig.fromEnvironment()` is always populated and `"Supabase authentication is not configured for this build."` never recurs.
- Never hardcode keys in Dart source files or commit `.env.local` to Git.
