import '../../agents/orchestrator/agricultural_event.dart';
import '../../data/models/crop_model.dart';
import '../../data/models/supporting_models.dart';
import '../../data/models/task_model.dart';
import '../../data/repositories/sqlite_notification_repository.dart';

/// Evaluates overdue tasks, approaching harvests, and cached weather risks on
/// demand / app resume, deduplicating events and persisting local notifications.
class ProactiveMonitorService {
  ProactiveMonitorService({
    required this.notificationRepository,
    AgriculturalEventProcessor? eventProcessor,
  }) : _eventProcessor = eventProcessor ?? AgriculturalEventProcessor();

  final SqliteNotificationRepository notificationRepository;
  final AgriculturalEventProcessor _eventProcessor;

  Future<int> evaluateAndNotify({
    required String ownerId,
    required List<FarmingTask> tasks,
    required List<CropRecord> crops,
    WeatherCache? latestWeather,
  }) async {
    int created = 0;
    final DateTime now = DateTime.now().toUtc();

    for (final FarmingTask task in tasks) {
      if (!task.isArchived &&
          task.status != TaskStatus.completed &&
          task.dueAt.isBefore(now)) {
        final AgriculturalEvent ev = AgriculturalEvent(
          type: AgriculturalEventType.overdueFarmingTask,
          ownerId: ownerId,
          farmId: task.farmId,
          dedupKey: 'overdue_${ownerId}_${task.id}',
        );
        if (_eventProcessor.markProcessedIfNew(ev)) {
          await notificationRepository.createNotification(
            NotificationRecord(
              ownerId: ownerId,
              userId: ownerId,
              title: 'Overdue Farming Task',
              body: '"${task.title}" is overdue. Open Daily Farming Tasks to complete or reschedule.',
              category: 'task_alert',
              isVoiceAlert: true,
            ),
          );
          created++;
        }
      }
    }

    for (final CropRecord crop in crops) {
      if (crop.status == 'active' && crop.expectedHarvestDate != null) {
        final int days = crop.expectedHarvestDate!.difference(now).inDays;
        if (days >= 0 && days <= 7) {
          final AgriculturalEvent ev = AgriculturalEvent(
            type: AgriculturalEventType.harvestApproaching,
            ownerId: ownerId,
            farmId: crop.farmId,
            cropRecordId: crop.id,
            dedupKey: 'harvest_${ownerId}_${crop.id}',
          );
          if (_eventProcessor.markProcessedIfNew(ev)) {
            await notificationRepository.createNotification(
              NotificationRecord(
                ownerId: ownerId,
                userId: ownerId,
                title: 'Harvest Approaching: ${crop.cropName}',
                body:
                    '${crop.cropName} is within $days day(s) of expected harvest. Prepare storage and harvest logging.',
                category: 'harvest_alert',
              ),
            );
            created++;
          }
        }
      }
    }

    if (latestWeather != null &&
        !latestWeather.isStaleAt(now) &&
        (latestWeather.rainfallMm ?? 0) >= 10.0) {
      final AgriculturalEvent ev = AgriculturalEvent(
        type: AgriculturalEventType.rainfallRisk,
        ownerId: ownerId,
        farmId: latestWeather.farmId,
        dedupKey: 'rain_${ownerId}_${latestWeather.id}',
      );
      if (_eventProcessor.markProcessedIfNew(ev)) {
        await notificationRepository.createNotification(
          NotificationRecord(
            ownerId: ownerId,
            userId: ownerId,
            title: 'Rainfall Alert (${latestWeather.rainfallMm!.toStringAsFixed(1)} mm)',
            body:
                'Consider postponing irrigation and inspecting field drainage.',
            category: 'weather_alert',
            isVoiceAlert: true,
          ),
        );
        created++;
      }
    }

    return created;
  }
}
