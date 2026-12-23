import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/agent_model.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [AgentActivityRepository] for persisting AI agent
/// decisions, approval flags, and execution outcomes.
class SqliteAgentActivityRepository extends SqliteBaseRepository
    implements AgentActivityRepository {
  const SqliteAgentActivityRepository(super.databaseService);

  @override
  Future<AgentActivity> logActivity(AgentActivity activity) async {
    await insertWithSync(table: DbTables.agentActivities, entity: activity);
    return activity;
  }

  @override
  Future<AgentActivity?> findById(
    String activityId, {
    required String ownerId,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.agentActivities,
      id: activityId,
      ownerId: ownerId,
    );
    return row == null ? null : AgentActivity.fromMap(row);
  }

  @override
  Future<List<AgentActivity>> listByOwner(
    String ownerId, {
    String? agentId,
    String? farmId,
  }) async {
    final List<String> clauses = <String>[];
    final List<Object?> args = <Object?>[];
    if (agentId != null) {
      clauses.add('agent_id = ?');
      args.add(agentId);
    }
    if (farmId != null) {
      clauses.add('farm_id = ?');
      args.add(farmId);
    }

    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.agentActivities,
      ownerId: ownerId,
      extraWhere: clauses.isEmpty ? null : clauses.join(' AND '),
      extraArgs: args,
      orderBy: 'executed_at DESC',
    );
    return rows.map(AgentActivity.fromMap).toList();
  }

  @override
  Future<List<AgentActivity>> listByFarm(
    String farmId, {
    required String ownerId,
  }) {
    return listByOwner(ownerId, farmId: farmId);
  }

  @override
  Future<AgentActivity> updateActivityStatus(
    String activityId, {
    required String ownerId,
    required String actionStatus,
    String? errorMessage,
  }) async {
    final AgentActivity? existing = await findById(
      activityId,
      ownerId: ownerId,
    );
    if (existing == null) {
      throw AppDatabaseException(
        'AgentActivity $activityId not found for owner $ownerId.',
      );
    }

    final AgentActivity updated = existing.copyWith(
      actionStatus: actionStatus,
      errorMessage: errorMessage,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateWithSync(table: DbTables.agentActivities, entity: updated);
    return (await findById(activityId, ownerId: ownerId)) ?? updated;
  }
}
