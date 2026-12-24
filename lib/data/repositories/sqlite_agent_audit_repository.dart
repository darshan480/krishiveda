import 'package:sqflite/sqflite.dart';

import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/agent_model.dart';
import 'sqlite_base_repository.dart';

/// Repository contract for persisted orchestrator recommendations, approval-gated
/// actions, and structured execution logs.
abstract interface class AgentAuditRepository {
  Future<AgentRecommendation> saveRecommendation(
    AgentRecommendation recommendation,
  );
  Future<List<AgentRecommendation>> listRecommendationsByOwner(String ownerId);

  Future<AgentAction> saveAction(AgentAction action);
  Future<AgentAction?> findActionById(
    String actionId, {
    required String ownerId,
  });
  Future<List<AgentAction>> listActionsByOwner(
    String ownerId, {
    String? actionStatus,
  });
  Future<AgentAction> updateActionStatus(
    String actionId, {
    required String ownerId,
    required String actionStatus,
    DateTime? executedAt,
    String? errorMessage,
  });

  Future<AgentExecutionLog> addExecutionLog(AgentExecutionLog log);
  Future<List<AgentExecutionLog>> listExecutionLogs(
    String ownerId, {
    String? activityId,
    String? actionId,
  });
}

/// SQLite implementation of [AgentAuditRepository] enforcing `owner_id` isolation.
class SqliteAgentAuditRepository extends SqliteBaseRepository
    implements AgentAuditRepository {
  const SqliteAgentAuditRepository(super.databaseService);

  @override
  Future<AgentRecommendation> saveRecommendation(
    AgentRecommendation recommendation,
  ) async {
    await insertWithSync(
      table: DbTables.agentRecommendations,
      entity: recommendation,
    );
    return recommendation;
  }

  @override
  Future<List<AgentRecommendation>> listRecommendationsByOwner(
    String ownerId,
  ) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.agentRecommendations,
      ownerId: ownerId,
      orderBy: 'created_at DESC',
    );
    return rows.map(AgentRecommendation.fromMap).toList();
  }

  @override
  Future<AgentAction> saveAction(AgentAction action) async {
    await insertWithSync(table: DbTables.agentActions, entity: action);
    return action;
  }

  @override
  Future<AgentAction?> findActionById(
    String actionId, {
    required String ownerId,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.agentActions,
      id: actionId,
      ownerId: ownerId,
    );
    return row == null ? null : AgentAction.fromMap(row);
  }

  @override
  Future<List<AgentAction>> listActionsByOwner(
    String ownerId, {
    String? actionStatus,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.agentActions,
      ownerId: ownerId,
      extraWhere: actionStatus != null ? 'action_status = ?' : null,
      extraArgs: actionStatus != null ? <Object?>[actionStatus] : const <Object?>[],
      orderBy: 'created_at DESC',
    );
    return rows.map(AgentAction.fromMap).toList();
  }

  @override
  Future<AgentAction> updateActionStatus(
    String actionId, {
    required String ownerId,
    required String actionStatus,
    DateTime? executedAt,
    String? errorMessage,
  }) async {
    final AgentAction? existing = await findActionById(
      actionId,
      ownerId: ownerId,
    );
    if (existing == null) {
      throw AppDatabaseException(
        'AgentAction $actionId not found for owner $ownerId.',
      );
    }
    final AgentAction updated = existing.copyWith(
      actionStatus: actionStatus,
      executedAt: executedAt ?? existing.executedAt,
      errorMessage: errorMessage,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateWithSync(table: DbTables.agentActions, entity: updated);
    return updated;
  }

  @override
  Future<AgentExecutionLog> addExecutionLog(AgentExecutionLog log) async {
    log.validate();
    final Database db = await databaseService.database;
    await db.insert(
      DbTables.agentExecutionLogs,
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return log;
  }

  @override
  Future<List<AgentExecutionLog>> listExecutionLogs(
    String ownerId, {
    String? activityId,
    String? actionId,
  }) async {
    final Database db = await databaseService.database;
    final List<String> where = <String>['owner_id = ?'];
    final List<Object?> args = <Object?>[ownerId];
    if (activityId != null) {
      where.add('activity_id = ?');
      args.add(activityId);
    }
    if (actionId != null) {
      where.add('action_id = ?');
      args.add(actionId);
    }
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.agentExecutionLogs,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'logged_at DESC',
    );
    return rows.map(AgentExecutionLog.fromMap).toList();
  }
}
