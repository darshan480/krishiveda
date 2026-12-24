# KRISHIVEDA — Feature Functionality Matrix (Phase A)

| # | Feature | UI Screen | Repo & DB | AI Tool | Classification | Notes / Gaps |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Authentication (Supabase + Offline) | Yes | Yes | N/A | PARTIALLY_WORKING | Auth works locally & Supabase endpoint reachable; email confirmation blocks automated two-account test. |
| 2 | Multi-role user profiles | Yes | Yes | No | FULLY_WORKING | 7 roles, photos, preferences persisted in SQLite. Missing `get_farmer_profile` AI tool. |
| 3 | Digital farm profile | Yes | Yes | Partial | FULLY_WORKING | `read_farm_info` exists; missing `get_plots`, `get_soil_profile`, `get_water_profile` tools. |
| 4 | Multiple farms and plots | Yes | Yes | Partial | FULLY_WORKING | CRUD + area validation (`AreaConverter`) verified. |
| 5 | Soil and water management | Yes | Yes | No | FULLY_WORKING | `SoilProfile`, `WaterSource`, `IrrigationProfile` CRUD works; no direct AI tools yet. |
| 6 | Crop management | Yes | Yes | Partial | FULLY_WORKING | CRUD works; `read_crop_records` exists, missing `create_crop_record` AI tool. |
| 7 | Crop recommendation | Yes | Yes (RF) | No | FULLY_WORKING | Offline 25-tree RF (99.77% test acc) works in UI; not exposed as standalone AI tool. |
| 8 | Crop disease detection | Yes | Yes (TFLite) | No | FULLY_WORKING | 38-class PlantVillage TFLite works in UI; no AI navigation tool to open it yet. |
| 9 | Crop rotation | Partial | Rules only | No | PARTIALLY_WORKING | Rule-based in `CropIntelligenceAgent`; no dedicated UI rotation planner. |
| 10 | Crop growth tracking | Yes | Yes | No | FULLY_WORKING | Inside `CropDetailScreen`; no AI tool yet. |
| 11 | Harvest management | Yes | Yes | No | FULLY_WORKING | Inside `CropDetailScreen`; no AI tool yet. |
| 12 | Waste to Value | Yes | Yes | Yes | PARTIALLY_WORKING | Local CRUD + `create_waste_listing_draft` work; cross-account buyer sync `NOT_YET_VERIFIED`. |
| 13 | Agricultural waste marketplace | Yes | Yes | Yes | PARTIALLY_WORKING | Local works; cloud multi-user visibility `NOT_YET_VERIFIED`. |
| 14 | Produce marketplace | Yes | Yes | Partial | PARTIALLY_WORKING | Local works; `create_produce_listing_draft` exists; missing `search_produce_listings` & `create_marketplace_request`. |
| 15 | Buyer and seller matching | Yes | Yes | Partial | PARTIALLY_WORKING | `Buyer Requirements` card opens `ProduceMarketplaceScreen` without focusing Buyer tab. |
| 16 | Live mandi prices | Yes | Cache only | No | EXTERNAL_DEPENDENCY_BLOCKED | `DATA_GOV_API_KEY` not set; cache UI works, no AI `get_mandi_prices` tool. |
| 17 | Equipment rental and sharing | Yes | Yes | Partial | PARTIALLY_WORKING | Local CRUD + `read_equipment_listings` work; booking requests & cloud sync `NOT_YET_VERIFIED`. |
| 18 | Cold storage | Yes | Yes | Partial | PARTIALLY_WORKING | Local CRUD + `read_cold_storage_listings` work; cross-account sync `NOT_YET_VERIFIED`. |
| 19 | Finance and loan management | Yes | Yes | Partial | FULLY_WORKING | Integer-paise ledger & EMI math work; `read_financial_summary` exists, missing `get_expenses`/`calculate_emi`. |
| 20 | Expense and income tracking | Yes | Yes | Partial | FULLY_WORKING | CRUD works; granular AI query tools missing. |
| 21 | Government schemes | Yes | Yes | No | PARTIALLY_WORKING | Seeded local schemes UI works; no AI `search_schemes`/`assess_scheme_eligibility` tool. |
| 22 | Crop insurance | Yes | Yes | No | FULLY_WORKING | Local `InsuranceRecord` CRUD works; no AI tool. |
| 23 | Smart irrigation | Yes | Yes | No | PARTIALLY_WORKING | Water/irrigation screen & `WeatherWaterAgent` rules work; no `get_irrigation_recommendation` tool. |
| 24 | Weather | Yes | Yes | Partial | PARTIALLY_WORKING | `OpenMeteoWeatherProvider` + cache work; `read_cached_weather` tool exists, missing live `get_forecast` tool. |
| 25 | Farming tasks | Yes | Yes | Yes | FULLY_WORKING | CRUD + `read_farming_tasks`, `create_farming_task`, `update_farming_task` work. |
| 26 | Worker management and hiring | Partial | Partial | No | PARTIALLY_WORKING | `WorkerProfile` & task worker name exist; Marketplace `Worker Hiring` routes to `FarmingTasksScreen` (no worker directory/hiring requests). |
| 27 | Farmer community | Yes | Yes (v5) | No | PARTIALLY_WORKING | Local CRUD/comments/report work; cross-account cloud sync `NOT_YET_VERIFIED`. |
| 28 | Knowledge Hub | Yes | Static list | No | PARTIALLY_WORKING | 6 categories + search work over 10 bundled articles; no RAG vector/keyword retriever for AI yet. |
| 29 | Sustainability dashboard | Yes | Yes | No | FULLY_WORKING | Computes metrics from real SQLite waste/equipment records. |
| 30 | Notifications | Yes | Yes | Yes | PARTIALLY_WORKING | In-app `ProactiveMonitorService` + `NotificationsScreen` work; `WorkManager` background periodic alerts `NOT_IMPLEMENTED`. |
| 31 | Cloud synchronization | Yes | Yes | No | NOT_YET_VERIFIED | `SyncEngine` + sanitized payloads + Supabase RLS deployed; live two-account end-to-end sync not yet verified. |
| 32 | Offline functionality | Yes | Yes | Yes | FULLY_WORKING | SQLite v5, TFLite, RF, deterministic agents work offline. |
| 33 | Multilingual functionality | Partial | Prefs | Partial | PARTIALLY_WORKING | EN/HI/MR UI strings & keyword router exist; full screen translation & Llama multilingual NLU incomplete. |
| 34 | AI conversation | Yes | Yes | Yes | PARTIALLY_WORKING | Deterministic keyword router only; no Llama LLM, no multi-turn memory, no follow-ups. |
| 35 | Speech recognition (STT) | Yes | N/A | N/A | NOT_YET_VERIFIED | `KrishiVoiceController` wired; live EN/HI/MR accuracy on `SM M176B` needs end-to-end verification. |
| 36 | Text-to-speech (TTS) | Yes | N/A | N/A | NOT_YET_VERIFIED | `FlutterTts` + approximate word-progress lip-sync wired; live EN/HI/MR voice pack playback needs verification. |
| 37 | Animated robot | Yes | N/A | N/A | FULLY_WORKING | 12 states, 6 mouth shapes, hover/blink/leaf animation verified in widget tests. |
| 38 | Master AI Orchestrator | Yes | Yes | Yes | PARTIALLY_WORKING | Deterministic planner, approvals & audit logs work; lacks Llama NLU, RAG, and AI navigation. |
| 39 | Six specialized AI agents | Yes | Yes | Partial | PARTIALLY_WORKING | Rule-based agents work; disconnected from several Phase F tools & Llama synthesis. |
