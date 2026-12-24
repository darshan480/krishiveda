import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/supporting_models.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [NotificationRepository] with owner isolation and
/// atomic sync queue recording.
class SqliteNotificationRepository extends SqliteBaseRepository
    implements NotificationRepository {
  const SqliteNotificationRepository(super.databaseService);

  Future<NotificationRecord> createNotification(
    NotificationRecord notification,
  ) async {
    await insertWithSync(
      table: DbTables.notificationRecords,
      entity: notification,
    );
    return notification;
  }

  @override
  Future<List<NotificationRecord>> listUnreadForUser(String userId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.notificationRecords,
      ownerId: userId,
      extraWhere: 'user_id = ? AND is_read = 0',
      extraArgs: <Object?>[userId],
      orderBy: 'created_at DESC',
    );
    return rows.map(NotificationRecord.fromMap).toList();
  }

  @override
  Future<void> markAsRead(
    String notificationId, {
    required String ownerId,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.notificationRecords,
      id: notificationId,
      ownerId: ownerId,
    );
    if (row == null) {
      throw AppDatabaseException(
        'Notification $notificationId not found for owner $ownerId.',
      );
    }
    final NotificationRecord existing = NotificationRecord.fromMap(row);
    final NotificationRecord updated = NotificationRecord(
      id: existing.id,
      ownerId: existing.ownerId,
      userId: existing.userId,
      title: existing.title,
      body: existing.body,
      category: existing.category,
      isRead: true,
      isVoiceAlert: existing.isVoiceAlert,
      scheduledAt: existing.scheduledAt,
      syncStatus: existing.syncStatus,
      lastSyncedAt: existing.lastSyncedAt,
      version: existing.version + 1,
      isDeleted: existing.isDeleted,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateWithSync(table: DbTables.notificationRecords, entity: updated);
  }
}
