# KRISHIVEDA – Proactive Notification Matrix

Implemented via `ProactiveMonitorService` (`lib/core/services/proactive_monitor_service.dart`), `AgriculturalEventProcessor` deduplication, and `NotificationsScreen` (Home top-right bell).

- **In-App Proactive Alerts (Verified):**
  - Overdue farming tasks (`Farm Operations Agent`)
  - Approaching harvests $\le 7$ days (`Crop Intelligence Agent`)
  - Heavy rainfall $\ge 10\text{ mm}$ from Open-Meteo/SQLite cache (`Weather & Water Agent`)
- **Limitations:** Continuous Android background periodic monitoring (`WorkManager`) and remote push notifications are not enabled; evaluation runs on-demand / on dashboard & notification center open. Live mandi price alerts require `DATA_GOV_API_KEY`.
