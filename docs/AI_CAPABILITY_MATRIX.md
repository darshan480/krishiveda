# KRISHIVEDA — AI Capability Matrix

**Note:** Automated unit/widget tests verify local logic and mocked LLM bridges; physical-device verification on `SM M176B` (`RZGL42EA4AR`) is pending USB debugging authorization.

| Feature | Manual Screen | Manual Status | Shared Repository | AI Read Tool | AI Write Tool | AI Nav Route | Approval Req. | Offline | Online Dep. | Device Verified |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Farms & Plots** | `MyFarmTab`, `FarmDetailScreen` | Working (local) | `SqliteFarmRepository`, `SqlitePlotRepository` | `read_farm_info` | — | `my_farm` | — | Yes | Cloud sync | No |
| **My Crop & Advisor** | `MyCropsScreen`, `CropRecommendationScreen` | Working (local + RF) | `SqliteCropRepository` | `read_crop_records` | — | `my_crop` | — | Yes | Cloud sync | No |
| **Crop Disease Screening** | `CropDiseaseDetectionScreen` | Working (TFLite 38 classes) | `SqliteCropRepository`, `DiseaseTfliteService` | — | — | `crop_disease` | — | Yes | — | No |
| **Weather & Alerts** | `IllustratedWeatherCard`, `WeatherForecastScreen` | Working (Open-Meteo + cache) | `SqliteWeatherCacheRepository`, `OpenMeteoWeatherProvider` | `get_live_weather_forecast`, `read_cached_weather` | — | — | — | Cache only | Open-Meteo | No |
| **Smart Irrigation** | `WaterIrrigationScreen` | Working (local) | `SqliteSoilAndWaterRepository` | `read_soil_and_water_profile`, `get_irrigation_recommendation` | — | `smart_irrigation` | — | Yes | Live rain | No |
| **Daily Farming Tasks** | `FarmingTasksScreen` | Working (local) | `SqliteTaskRepository` | `read_farming_tasks` | `create_farming_task`, `update_farming_task` | — | Yes (`create`/`update`) | Yes | Cloud sync | No |
| **Finance & Monthly Expenses** | `FinanceLoansScreen` | Working (paise + EMI) | `SqliteFinanceRepository`, `SqliteServicesRepository` | `read_monthly_expenses`, `read_financial_summary` | — | `finance_loans` | — | Yes | Cloud sync | No |
| **Government Schemes & Insurance** | `SchemesAndInsuranceScreen` | Working (seeded + local) | `SqliteServicesRepository` | `search_government_schemes`, `read_insurance_records` | — | `government_schemes` | — | Yes | — | No |
| **Waste to Value** | `WasteMarketplaceScreen` | Working (local) | `SqliteMarketplaceRepository` | `read_waste_listings` | `create_waste_listing_draft` | `waste_to_value` | Yes (`draft`) | Yes | Cloud sync | No |
| **Agri Equipment** | `EquipmentAndStorageScreen` | Working (local) | `SqliteMarketplaceRepository` | `read_equipment_listings` | — | `agri_equipment` | — | Yes | Cloud sync | No |
| **Produce & Buyer Matching** | `ProduceMarketplaceScreen` | Working (local, tab index fixed) | `SqliteMarketplaceRepository` | `read_buyer_requirements` | `create_produce_listing_draft` | `marketplace` | Yes (`draft`) | Yes | Cloud sync | No |
| **Cold Storage Finder** | `EquipmentAndStorageScreen` | Working (local) | `SqliteMarketplaceRepository` | `read_cold_storage_listings` | — | — | — | Yes | Cloud sync | No |
| **Worker Hiring** | `WorkerHiringScreen` | Working (local `worker_profiles` + requests) | `SqliteMarketplaceRepository` | — | — | — | Yes | Yes | Cross-user sync | No |
| **Live Mandi Prices** | `MandiAndKnowledgeScreen` | Cache only (API key unset) | `DataGovMandiPriceProvider` | — | — | — | — | Cache only | `DATA_GOV_API_KEY` | No |
| **Knowledge Hub** | `KnowledgeHubScreen` | Working (10 static guides) | Static list (RAG pending) | — | — | `knowledge_hub` | — | Yes | Video links | No |
| **Notifications** | `NotificationsScreen` | In-app only (`ProactiveMonitorService`) | `SqliteNotificationRepository` | — | `create_notification_event` | — | — | Yes | No WorkManager | No |
| **Auth, Roles & Settings** | `MyProfileScreen`, `SettingsScreen` | Working (local + Supabase) | `AuthRepository`, `SqliteUserRepository` | — | — | — | Always | Offline restore | Supabase Auth | Partial |
