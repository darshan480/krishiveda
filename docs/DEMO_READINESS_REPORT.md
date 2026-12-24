# KRISHIVEDA Demo Readiness Report

**Decision:** **Conditional demo readiness for a prepared single-user/local prototype. Not ready to claim a complete multi-user agriculture ecosystem or verified cross-account marketplace.**

## Safe demo claims

- Local farm, plot, crop, soil/water, task, and finance records can be created and used in local decision support.
- The application includes offline crop recommendation and disease screening code paths, with confidence/safety messaging.
- The orchestrator has deterministic offline fallback, an optional FastAPI/Ollama goal-planning path, a bounded tool allowlist, approval gating for consequential actions, and local audit history.
- Open-Meteo, AGMARKNET, official agricultural YouTube metadata, and government-scheme data have integration code paths with cache/fallback behavior. Availability and data coverage depend on network/configuration.
- A local buyer requirement can be compared with a local produce listing; a local worker hire request can be saved.

## Claims to avoid until repaired and verified

- “All 28 features are fully working.” Several are local-only, incomplete, externally dependent, or not verified across two accounts.
- “Marketplace connects farmers and buyers/providers.” Current screens are owner-local and have no general remote pull path or complete request response lifecycle.
- “Worker hiring sends a complete job offer and the worker can accept.” Work details are not saved; worker profile cloud sync is absent; party visibility/status actions are incomplete.
- “Equipment sharing/finder books equipment.” The screen manages current-owner equipment and storage listings; no booking workflow is present.
- “Waste listing is visible to local buyers.” UI is owner-only and direct status edits bypass the request lifecycle.
- “Cloud synchronization works for all modules.” Current engine is push-only; migration deployment and live RLS/two-account behavior were not verified in this audit.
- “AI can reliably perform every feature.” Tool routing, intent context, navigation allowlist, dependency status, and backend reachability all have source-level gaps.
- “Video search understands or summarizes video content.” It returns metadata only; card tap copies the URL.
- “Government schemes are guaranteed eligible” or “application is submitted.” Service output is informational and eligibility must be confirmed with official sources.

## Demo blockers to check before an approved run

These are preparation recommendations only; this audit did not perform them, to avoid touching active services/evaluation:

1. Use a dedicated demo account and a clean, seeded local dataset; avoid showing private records from another local account.
2. Verify the intended backend/Ollama endpoint is reachable from the specific device. The app default is `127.0.0.1:8000`; physical-device use needs a valid network route/ADB reverse. Show online/offline mode honestly.
3. Check SQLite initialization, Supabase environment, migration deployment, and session state before demonstration. A failed initialization is caught and the app may continue degraded.
4. Confirm Open-Meteo coordinates/cache, AGMARKNET locality/date, scheme freshness, and video feed availability. Do not use stale/demo data as live evidence.
5. Present marketplace screens as local workflow prototypes. Do not promise the other party received a request or can respond.
6. Confirm speech language packs and microphone permissions on the actual phone if voice is part of the demo.
7. Keep the frozen Antigravity evaluation untouched; do not start another baseline or run overlapping model workloads during it.

## Suggested low-risk demo flow

1. Show a farmer’s farm and active crop, then explain what data is local and user-entered.
2. Run one disease-screening or crop recommendation flow and explain that it is a screening/recommendation with uncertainty, not a diagnosis or guaranteed yield.
3. Ask one general agricultural question and one farm-specific question. Show the online/offline mode and the evidence/approval state. If the backend is unavailable, demonstrate the deterministic fallback without describing it as LLM output.
4. Create a task recommendation and explicitly approve it; verify the task appears in the local task list.
5. Show one local listing/match and state clearly that it is local-only until cross-account synchronization and party workflows are verified.
6. Show a weather/mandi/scheme screen only when its source and fetched date are visible and current.

## Go / no-go summary

| Demo scope | Readiness |
|---|---|
| Single-user farm records + local advisory prototype | **Go with a prepared dataset and honest caveats** |
| Live Llama goal planning on a preconfigured PC/device setup | **Conditional; verify existing runtime state without restarting it** |
| Two-account marketplace, worker hiring, community exchange | **No-go for completion claims** |
| Cloud sync/RLS correctness | **No-go until migration and two-account push/pull are verified** |
| 28-feature completion claim | **No-go** |

## Audit evidence boundary

This report is not the result of the active 100-scenario baseline. No scenario, service, process, device, test, or build was run by Codex. The current result of Antigravity’s evaluation must be reported by its owner when complete.

