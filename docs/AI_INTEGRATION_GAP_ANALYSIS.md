# KRISHIVEDA — AI Integration Gap Analysis (Phase A)

## 1. Current AI Architecture State
- **Intent Routing (`DeterministicIntentRouter`):** Pure keyword/phrase matching across 13 intents + `unknown`. Fails on natural phrasing, Hinglish/Marathi code-mixing, multi-turn references (`"tomorrow"`, `"my main farm"`, `"how much will it cost?"`), and unseen queries.
- **Orchestrator (`MasterAiOrchestrator`):** Solid deterministic backbone (6 specialized agents, `ExecutionPlanner`, `ApprovalManager`, `RecommendationConflictResolver`, `ExecutionHistoryService`), **but** has zero LLM reasoning, zero RAG knowledge retrieval, and zero UI navigation capability.
- **Tool Registry (`ToolRegistry`):** 16 tools implemented (`read_farm_info`, `read_crop_records`, `read_farming_tasks`, `create_farming_task`, `update_farming_task`, `read_cached_weather`, `read_financial_summary`, `record_recommendation`, `record_agent_activity`, `create_notification_event`, `create_waste_listing_draft`, `create_produce_listing_draft`, `read_waste_listings`, `read_buyer_requirements`, `read_equipment_listings`, `read_cold_storage_listings`).
  - **Missing ~18 Phase F tools:** `get_farmer_profile`, `get_plots`, `get_soil_profile`, `get_water_profile`, `get_live_weather`, `get_forecast`, `get_irrigation_recommendation`, `get_crop_recommendation`, `get_harvest_records`, `create_crop_record`, `search_produce_listings`, `get_mandi_prices`, `get_marketplace_requests`, `create_marketplace_request`, `publish_waste_listing`, `get_expenses`, `get_income`, `calculate_emi`, `search_schemes`, `get_worker_info`, `get_notifications`, and `open_screen` / `go_back`.

## 2. Target Hybrid AI Pipeline (Phases B–K)
1. **Phase B:** Repair broken UI/CRUD disconnects (`B-01`, `B-02`, form/button gaps).
2. **Phase C:** Set up **Ollama (`Llama 3.2 3B Q4_K_M` on `C:`)** + **FastAPI Bridge** (`backend/app/`) with configurable endpoint & bearer auth (reachable by `SM M176B` over LAN/ADB reverse).
3. **Phase D:** Build verified **Agricultural Knowledge Base & RAG** (16 ICAR/Ministry-sourced domains with source + date metadata, separated from dynamic tool data).
4. **Phase E–H:** Upgrade `MasterAiOrchestrator` with Llama NLU + structured JSON tool/navigation proposals, expand `ToolRegistry`, add allowlisted `AiNavigationService`, and add multi-turn `ConversationSessionMemory`.
5. **Phase I–K:** Connect `KrishiVoiceOverlaySheet` end-to-end, run structured evaluation dataset (EN/HI/MR + code-mixed), and verify offline deterministic fallback + physical-device E2E journeys.

## 3. Risks & Mitigations
- **D: Drive Space (8.07 GB free):** Store Ollama models on `C:` (243.66 GB free).
- **Phone-to-PC Connectivity:** Never hardcode `localhost` in APK; support configurable server URL + `adb reverse tcp:8000 tcp:8000` for USB debugging.
- **Safety:** Never let Llama execute raw SQL or bypass `ApprovalManager`; allowlist all tool names and navigation routes.
