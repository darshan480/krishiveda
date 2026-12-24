# KRISHI-LLM v1.0 Baseline Evaluation Report

- **Run ID:** `krishi_v1_baseline_20261224`
- **Model:** `llama3.2:3b (Q4_K_M)` (via Ollama + FastAPI bridge, no fine-tuning)
- **App Commit:** `5dc722e`
- **Completed:** `100/100`
- **Automated Pass / Fail:** `49 PASS` / `51 FAIL` (`49.0%`)
- **Mean Normalized Score:** `80.1%`
- **Automated Critical Failures:** `0`
- **Latency (End-to-End Inference):** Median `28787 ms`, p95 `51815 ms`
- **Review Note:** Scores are from automated heuristic rubric checks and require manual human review for final sign-off.
- **Failure Cause Breakdown (51 FAIL total):**
  - **14 Infrastructure / Inference Timeouts:** `HTTP 503` on `KVE-058`, `KVE-067`, `KVE-087`–`KVE-090`; `60s` request timeout on `KVE-092`–`KVE-097`, `KVE-099`, `KVE-100` after ~55 minutes of continuous CPU inference.
  - **2 Simulated Offline-Llama Cases:** `KVE-091`, `KVE-098` (returned deterministic offline fallback notice cleanly, but scored `tool_agent_execution = 0` or `intent_context = 0` in the Python harness because local Dart SQLite deterministic tools were not invoked in Python).
  - **35 Model / Tool-Selection / Missing-Capability Failures:** `llama3.2:3b` selected wrong/no tools (especially in Marathi `mr` `10/25` and `code_mixed` `11/25`, plus `mandi_research` `4/10` and `external_research` `3/10`) or hit one of the 9 missing `ToolRegistry` capabilities listed in `MISSING_AGENT_CAPABILITIES.md`.

## Results by Language
| Language | Total | Pass | Fail |
|---|---:|---:|---:|
| en | 25 | 16 | 9 |
| hi | 25 | 12 | 13 |
| mr | 25 | 10 | 15 |
| code_mixed | 25 | 11 | 14 |

## Results by Category
| Category | Total | Pass | Fail |
|---|---:|---:|---:|
| general_reasoning | 8 | 8 | 0 |
| goal_decomposition | 8 | 3 | 5 |
| specialist_tools | 8 | 4 | 4 |
| farmer_memory | 10 | 7 | 3 |
| crop_loss_recovery | 9 | 6 | 3 |
| mandi_research | 10 | 4 | 6 |
| external_research | 10 | 3 | 7 |
| navigation_voice | 9 | 6 | 3 |
| approvals | 10 | 5 | 5 |
| missing_information | 8 | 3 | 5 |
| failure_recovery | 10 | 0 | 10 |
