import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/database/database_constants.dart';
import '../../core/services/database_service.dart';
import '../models/base_entity.dart';
import '../models/sync_queue_item.dart';

/// Shared SQLite CRUD, ownership-scoping, and atomic sync-queue helpers to
/// prevent duplicate database logic across repositories.
abstract class SqliteBaseRepository {
  const SqliteBaseRepository(this.databaseService);

  final DatabaseService databaseService;

  /// Reads a single non-deleted row scoped to [ownerId].
  Future<Map<String, Object?>?> findRowByIdScoped({
    required String table,
    required String id,
    required String ownerId,
  }) async {
    final Database db = await databaseService.database;
    final List<Map<String, Object?>> rows = await db.query(
      table,
      where: '${DbColumns.id} = ? AND ${DbColumns.ownerId} = ? AND ${DbColumns.isDeleted} = 0',
      whereArgs: <Object?>[id, ownerId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Lists active rows scoped to [ownerId] with optional additional conditions.
  Future<List<Map<String, Object?>>> queryRowsScoped({
    required String table,
    required String ownerId,
    String? extraWhere,
    List<Object?> extraArgs = const <Object?>[],
    String? orderBy,
  }) async {
    final Database db = await databaseService.database;
    final StringBuffer whereClause = StringBuffer(
      '${DbColumns.ownerId} = ? AND ${DbColumns.isDeleted} = 0',
    );
    final List<Object?> args = <Object?>[ownerId];
    if (extraWhere != null && extraWhere.trim().isNotEmpty) {
      whereClause.write(' AND ($extraWhere)');
      args.addAll(extraArgs);
    }

    return db.query(
      table,
      where: whereClause.toString(),
      whereArgs: args,
      orderBy: orderBy ?? '${DbColumns.createdAt} DESC',
    );
  }

  /// Atomically inserts [entity] into [table] and enqueues a `create` sync item.
  Future<void> insertWithSync({
    required String table,
    required SyncableEntity entity,
  }) async {
    entity.validate();
    final Map<String, Object?> values = entity.toMap();

    await databaseService.runInTransaction((Transaction txn) async {
      await txn.insert(
        table,
        values,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await enqueueSyncInTxn(
        txn: txn,
        ownerId: entity.ownerId,
        entityType: table,
        entityId: entity.id,
        operationType: SyncOperationType.create,
        payload: values,
      );
    });
  }

  /// Atomically updates [entity] scoped by [ownerId] and increments `version`.
  Future<int> updateWithSync({
    required String table,
    required SyncableEntity entity,
  }) async {
    entity.validate();
    final Map<String, Object?> values = <String, Object?>{
      ...entity.toMap(),
      DbColumns.updatedAt: ModelCodec.toUtcIso(DateTime.now()),
      DbColumns.syncStatus: SyncStatus.pending.value,
      DbColumns.version: entity.version + 1,
    };

    return databaseService.runInTransaction((Transaction txn) async {
      final int updated = await txn.update(
        table,
        values,
        where: '${DbColumns.id} = ? AND ${DbColumns.ownerId} = ? AND ${DbColumns.isDeleted} = 0',
        whereArgs: <Object?>[entity.id, entity.ownerId],
      );
      if (updated > 0) {
        await enqueueSyncInTxn(
          txn: txn,
          ownerId: entity.ownerId,
          entityType: table,
          entityId: entity.id,
          operationType: SyncOperationType.update,
          payload: values,
        );
      }
      return updated;
    });
  }

  /// Atomically soft-deletes a record scoped by [ownerId] and records sync item.
  Future<int> softDeleteWithSync({
    required String table,
    required String id,
    required String ownerId,
  }) async {
    final String nowIso = ModelCodec.toUtcIso(DateTime.now());
    return databaseService.runInTransaction((Transaction txn) async {
      final int updated = await txn.update(
        table,
        <String, Object?>{
          DbColumns.isDeleted: 1,
          DbColumns.updatedAt: nowIso,
          DbColumns.syncStatus: SyncStatus.pending.value,
        },
        where: '${DbColumns.id} = ? AND ${DbColumns.ownerId} = ? AND ${DbColumns.isDeleted} = 0',
        whereArgs: <Object?>[id, ownerId],
      );
      if (updated > 0) {
        await enqueueSyncInTxn(
          txn: txn,
          ownerId: ownerId,
          entityType: table,
          entityId: id,
          operationType: SyncOperationType.delete,
          payload: <String, Object?>{
            DbColumns.id: id,
            DbColumns.ownerId: ownerId,
            DbColumns.isDeleted: 1,
            DbColumns.updatedAt: nowIso,
          },
        );
      }
      return updated;
    });
  }

  /// Inserts a [SyncQueueItem] inside an active SQLite transaction.
  Future<void> enqueueSyncInTxn({
    required Transaction txn,
    required String ownerId,
    required String entityType,
    required String entityId,
    required SyncOperationType operationType,
    Map<String, Object?>? payload,
  }) async {
    final SyncQueueItem item = SyncQueueItem(
      ownerId: ownerId,
      entityType: entityType,
      entityId: entityId,
      operationType: operationType,
      payloadJson: payload == null ? null : jsonEncode(payload),
    );
    item.validate();
    await txn.insert(DbTables.syncQueueItems, item.toMap());
  }
}
