import 'package:sqflite/sqflite.dart';

import '../../core/database/database_constants.dart';
import '../../core/services/database_service.dart';
import '../models/base_entity.dart';
import '../models/sync_queue_item.dart';
import 'repository_contracts.dart';

/// SQLite implementation of [SyncRepository] managing offline sync queue
/// entries without performing network cloud synchronization yet.
class SqliteSyncRepository implements SyncRepository {
  const SqliteSyncRepository(this.databaseService);

  final DatabaseService databaseService;

  @override
  Future<SyncQueueItem> enqueue(SyncQueueItem item) async {
    item.validate();
    final Database db = await databaseService.database;
    await db.insert(
      DbTables.syncQueueItems,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return item;
  }

  @override
  Future<List<SyncQueueItem>> listPending({
    String? ownerId,
    int limit = 100,
  }) async {
    final Database db = await databaseService.database;
    final String where = ownerId == null
        ? 'status = ?'
        : 'status = ? AND ${DbColumns.ownerId} = ?';
    final List<Object?> args = ownerId == null
        ? <Object?>[SyncStatus.pending.value]
        : <Object?>[SyncStatus.pending.value, ownerId];

    final List<Map<String, Object?>> rows = await db.query(
      DbTables.syncQueueItems,
      where: where,
      whereArgs: args,
      orderBy: '${DbColumns.createdAt} ASC',
      limit: limit,
    );
    return rows.map(SyncQueueItem.fromMap).toList();
  }

  @override
  Future<List<SyncQueueItem>> listByStatus(
    SyncStatus status, {
    String? ownerId,
  }) async {
    final Database db = await databaseService.database;
    final String where = ownerId == null
        ? 'status = ?'
        : 'status = ? AND ${DbColumns.ownerId} = ?';
    final List<Object?> args = ownerId == null
        ? <Object?>[status.value]
        : <Object?>[status.value, ownerId];

    final List<Map<String, Object?>> rows = await db.query(
      DbTables.syncQueueItems,
      where: where,
      whereArgs: args,
      orderBy: '${DbColumns.createdAt} ASC',
    );
    return rows.map(SyncQueueItem.fromMap).toList();
  }

  @override
  Future<void> markSynced(String queueItemId) async {
    await _updateStatus(queueItemId, SyncStatus.synced);
  }

  @override
  Future<void> markFailed(String queueItemId, String errorMessage) async {
    final Database db = await databaseService.database;
    await db.rawUpdate(
      'UPDATE ${DbTables.syncQueueItems} '
      'SET status = ?, retry_count = retry_count + 1, last_error = ?, '
      '${DbColumns.updatedAt} = ? '
      'WHERE ${DbColumns.id} = ?',
      <Object?>[
        SyncStatus.failed.value,
        errorMessage,
        ModelCodec.toUtcIso(DateTime.now()),
        queueItemId,
      ],
    );
  }

  @override
  Future<void> markConflict(String queueItemId, String conflictDetails) async {
    await _updateStatus(
      queueItemId,
      SyncStatus.conflict,
      lastError: conflictDetails,
    );
  }

  Future<void> _updateStatus(
    String queueItemId,
    SyncStatus status, {
    String? lastError,
  }) async {
    final Database db = await databaseService.database;
    await db.update(
      DbTables.syncQueueItems,
      <String, Object?>{
        'status': status.value,
        'last_error': lastError,
        DbColumns.updatedAt: ModelCodec.toUtcIso(DateTime.now()),
      },
      where: '${DbColumns.id} = ?',
      whereArgs: <Object?>[queueItemId],
    );
  }

  @override
  Future<int> countPending({String? ownerId}) async {
    final Database db = await databaseService.database;
    final String where = ownerId == null
        ? 'status = ?'
        : 'status = ? AND ${DbColumns.ownerId} = ?';
    final List<Object?> args = ownerId == null
        ? <Object?>[SyncStatus.pending.value]
        : <Object?>[SyncStatus.pending.value, ownerId];

    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM ${DbTables.syncQueueItems} WHERE $where',
      args,
    );
    return (rows.first['cnt'] as int?) ?? 0;
  }

  @override
  Future<void> purgeSynced() async {
    final Database db = await databaseService.database;
    await db.delete(
      DbTables.syncQueueItems,
      where: 'status = ?',
      whereArgs: <Object?>[SyncStatus.synced.value],
    );
  }
}
