# KRISHIVEDA — Feature Roadmap & Tracker

All 28 features from the complete project roadmap are tracked below. Only Phase 1 foundation items are active initially.

| # | Feature | Target Priority | Offline Capability | Status |
| :-: | :--- | :--- | :--- | :--- |
| 1 | Multi-role registration and login | Phase 3A | Partial (offline session restore only) | Auth Foundation Implemented (Needs Supabase Env Keys for Live Auth) |
| 2 | Role-based profiles and badges | Phase 3B | Yes | Implemented (7 Roles, Forms, Badges, Offline Sync Queue) |
| 3 | Digital Farm Profile | Phase 5 | Yes (SQLite primary) | Implemented (Multi-farm, Plots, Soil, Water, Irrigation, Agent Context) |
| 4 | Multiple farm and plot management | Phase 5 | Yes | Implemented (Add, Edit, Archive, Delete, Area Unit Conversion & Validation) |
| 5 | My Crop Management | Phase 5 | Yes | Implemented (Crops, Growth Timeline, Farmer-Reported Disease/Treatment, Harvests) |
| 6 | Crop Disease Detection | Phase 8 | Yes (TFLite on-device) | Implemented (`DiseaseTfliteService`, `CropDiseaseDetectionScreen`, History & Agent Workflow) |
| 7 | Agricultural Waste Marketplace (Waste-to-Wealth) | Phase 9 | Partial (local + sync queue) | Implemented Locally (`WasteMarketplaceScreen` + AI Draft Workflow; Cloud Sync in Phase 11) |
| 8 | Government Schemes and Insurance | Phase 9 | Partial (cached official refs) | Implemented (`SchemesAndInsuranceScreen`, PM-KISAN/PMFBY/KCC + Insurance CRUD) |
| 9 | Crop Information Library | Phase 9 | Yes (bundled/cached) | Implemented (`MandiAndKnowledgeScreen` Knowledge Hub) |
| 10 | Agricultural Knowledge Hub | Phase 9 | Partial (offline text) | Implemented (`MandiAndKnowledgeScreen` Knowledge Hub) |
| 11 | Buyer and Seller Profiles | Phase 9 | Partial | Local `BuyerRequirement` & Matching Implemented (Cross-User Sync in Phase 11) |
| 12 | Crop Produce Marketplace | Phase 9 | Partial | Implemented Locally (`ProduceMarketplaceScreen` + Buyer Matching) |
| 13 | Live Mandi Prices | Phase 9 | Cached with stale indicator | Cache UI & Repo Implemented (Live API in Phase 11) |
| 14 | Financial and Loan Management | Phase 9 | Yes (local ledger & math) | Implemented (`FinanceLoansScreen`: Ledger, Loans, 0%/Reducing EMI) |
| 15 | Cold Storage Finder | Phase 9 | Cached directory | Local Facility Directory Implemented (Live Directory in Phase 11) |
| 16 | Daily Farming Task Manager | Phase 5 | Yes | Implemented (Today, Upcoming, Overdue, Completed, Archived, Reschedule) |
| 17 | AI Agent Activity History | Phase 6 | Yes | Implemented (SQLite Activities, Recommendations, Approvals, Execution Logs) |
| 18 | Farmer Community | Phase 11 | Partial (offline queue) | Local CRUD + Comments + Sync Queue Implemented (`CommunityScreen`) |
| 19 | Weather Dashboard | Phase 11 | Cached with stale indicator | Live Open-Meteo + SQLite Cache Fallback Implemented (`HomeDashboardTab` & `WeatherWaterAgent`) |
| 20 | Farm Equipment Marketplace | Phase 9 | Partial | Implemented Locally (`EquipmentAndStorageScreen`) |
| 21 | Sustainability Impact Dashboard | Phase 9 | Yes | Implemented (`SustainabilityDashboardScreen` with Real Waste & Income Metrics) |
| 22 | Smart Notification Center | Phase 11 | Yes (local notifications) | Implemented (`ProactiveMonitorService` + `NotificationsScreen`) |
| 23 | Farm Worker Hiring and Management | Phase 3 | Partial | Planned |
| 24 | Multilingual Support | Phase 10 | Yes (bundled localization) | Implemented (`AppStrings` EN/HI/MR + Hindi/Marathi Intent Routing) |
| 25 | Animated AI Robot Companion | Phase 10 | Yes | Implemented (`KrishiRobotAvatar` 11 States + Reduced Motion) |
| 26 | Personalized Prediction Engine | Phase 8 | Yes (RF + Rules + TFLite) | Implemented (`PersonalizedPredictionEngine`, `CropRfInferenceService`, `CropRecommendationScreen`) |
| 27 | Proactive Voice Notifications | Phase 10 | Yes (Android TTS) | Implemented (`KrishiVoiceController`, `speech_to_text`, `flutter_tts`, Daily Briefing) |
| 28 | Offline Data Management and Synchronization | Phase 11 | Core Infrastructure | `SyncEngine` + `SyncStatusScreen` + Supabase RLS Migration Ready |
