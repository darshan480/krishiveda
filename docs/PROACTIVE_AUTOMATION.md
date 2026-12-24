# KRISHIVEDA – Proactive Agent Automation & Smart Notifications

## Implementation
- `lib/core/services/proactive_monitor_service.dart`: `ProactiveMonitorService`.
- `lib/features/more/presentation/screens/notifications_screen.dart`: `NotificationsScreen` (accessible from the Home Dashboard bell icon and More -> Notifications).

## Evaluated Triggers
1. **Overdue Farming Tasks:** Active tasks with `dueAt` before `DateTime.now().toUtc()`.
2. **Approaching Harvests:** Active `CropRecord` entries with `expectedHarvestDate` within 7 days.
3. **Heavy Rainfall Alert:** Cached or live weather with `rainfallMm >= 10.0`.

## Deduplication
Uses `AgriculturalEventProcessor.markProcessedIfNew` with deterministic `dedupKey`s so repeated evaluations do not spam duplicate `NotificationRecord` rows.
