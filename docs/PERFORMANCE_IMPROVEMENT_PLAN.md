# Performance Improvement Plan

This is a source-based plan. No profiling or device benchmark was performed, so it avoids claims about measured latency or frame rate. Priorities target work visible in code that can grow with farm, task, marketplace, or feed volume.

## High impact

| Priority | Hot path | Current source pattern | Proposed improvement | Validation to run after approval |
|---|---|---|---|---|
| **P1** | Dashboard refresh | `DashboardController.loadDashboardData` awaits five repository reads serially, then loops farms and awaits soil, water, and irrigation reads separately. Orchestrator submission reloads dashboard after each request/approval. | Parallelize independent owner-scoped reads with `Future.wait`; add repository methods to batch related data per owner/farm; avoid full reload for unchanged dashboard slices; cancel/stale-guard overlapping loads. | Measure cold/warm dashboard load at 1, 10, 50 farms; inspect SQLite query count; test account switch during pending loads. |
| **P1** | Typing in marketplace search | Produce and waste screens call `_load()` for each `onChanged`; overlapping asynchronous queries may race and older results can overwrite newer search state. | Debounce ~250–350 ms, cancel/sequence requests with generation tokens, query on submit when appropriate, and retain current results while filtering. | Automated rapid typing test and profile repeated local search at 100/1,000 rows. |
| **P1** | Open-Meteo calls on screen construction/resume | Weather card/forecast paths can make outbound requests with 8-second timeout; no shared in-flight request coalescing is visible. Multiple widgets/refreshes may duplicate requests. | Add provider-level in-flight dedupe by farm+coordinates, stale-while-revalidate UI, explicit refresh control and bounded retry/backoff. | Count calls per navigation/resume and test timeout/offline cache path. |
| **P1** | Home mandi ticker history | For up to 20 ticker entries, `_computeChanges` awaits one historical SQLite query per item sequentially. | Add one batched history query grouped by exact commodity/market/variety/grade/unit; calculate deltas in memory. Cache result until next data refresh. | Compare query count and first ticker render at 20, 100, 500 cache rows. |

## Medium impact

| Priority | Hot path | Current source pattern | Proposed improvement | Validation to run after approval |
|---|---|---|---|---|
| **P2** | Official YouTube RSS fallback | Backend RSS channels are fetched sequentially; Flutter direct fallback also fetches up to three channels serially, each with up to 8-second waits. This can make search feel slow when backend is unreachable. | Fetch channels concurrently with a shared timeout and partial-result policy; use cached metadata immediately; add request dedupe and visible freshness. | Simulate one slow and one failed feed; verify partial results and bounded total duration. |
| **P2** | Full LLM planning round-trip | Online goal request uses plan call and may use replan then synthesis, each constructing a fresh HTTP client. Ollama timeout defaults to 45 s; mobile gateway timeout is 25 s. | Reuse backend HTTP clients; align timeouts; impose a total deadline, token/output bounds, and cancellation; return step progress before synthesis. | Capture request timings for general, one-tool, multi-step, timeout cases; ensure phone deadline > intended backend budget. |
| **P2** | Disease model startup and inference | TFLite model is 11 MB per docs/assets; `Interpreter.fromAsset` is lazy but initialization/inference occur from the async service without visible isolate/delegate configuration. | Keep lazy initialization, add one shared initialized service, benchmark native CPU first, and move expensive inference to supported background isolate/native worker if measured. Dispose interpreter on lifecycle where safe. | Profile cold model load, preprocessing, inference, memory, and repeated runs on target low-end Android. |
| **P2** | Dashboard farm child loading | Three separate child queries per farm scale linearly and serially. | Batch by farm IDs or use joins/IN queries and group results; index `(owner_id, farm_id, is_deleted)` where schema supports it. | SQLite EXPLAIN QUERY PLAN and 1/10/50-farm fixture benchmarks. |
| **P2** | Activity history / audit growth | History is owner-scoped but can load full collections for activity, recommendations, actions, and logs. No pagination is visible in controller contract. | Add limit/cursor paging and retain newest N on initial view; load detail on demand. | Stress with 10k audit rows and verify bounded memory/render work. |

## Low-cost cleanup

- Reuse repositories/providers and coalesce identical requests across screens.
- Keep DB work off large widget rebuild paths; subscribe to narrow state selectors where practical.
- Ensure every timer, stream, HTTP client, and interpreter has a clear lifecycle. `HomeMandiTicker` does cancel its timer and respects `TickerMode`/reduced motion; preserve that behavior.
- Use lazy lists for potentially large feed/history lists; avoid building entire result collections into child widgets.
- Cache parsed immutable model metadata (e.g. static crop RF model) only where memory and lifecycle are understood.
- Replace unbounded debug logs and large response payloads with summarized data in production.

## Performance risks versus confirmed defects

- **Confirmed source patterns:** serial dashboard reads, serial per-farm child reads, per-keystroke reload, N sequential ticker-history queries, serial RSS fetch, and an LLM timeout mismatch (client 25 s, server/model setting 45 s).
- **Not established:** actual jank, memory exhaustion, slow-device inference time, database lock contention, HTTP response distributions, or battery impact. Those require profiling on target hardware and representative data.

