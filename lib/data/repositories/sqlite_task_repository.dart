import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/task_model.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [TaskRepository] for daily farm operations.
class SqliteTaskRepository extends SqliteBaseRepository
    implements TaskRepository {
  const SqliteTaskRepository(super.databaseService);

  @override
  Future<FarmingTask> createTask(FarmingTask task) async {
    await insertWithSync(table: DbTables.farmingTasks, entity: task);
    return task;
  }

  @override
  Future<FarmingTask?> findById(
    String taskId, {
    required String ownerId,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.farmingTasks,
      id: taskId,
      ownerId: ownerId,
    );
    return row == null ? null : FarmingTask.fromMap(row);
  }

  @override
  Future<List<FarmingTask>> listByFarm(
    String farmId, {
    required String ownerId,
    TaskStatus? status,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.farmingTasks,
      ownerId: ownerId,
      extraWhere: status == null ? 'farm_id = ?' : 'farm_id = ? AND status = ?',
      extraArgs: status == null
          ? <Object?>[farmId]
          : <Object?>[farmId, status.value],
      orderBy: 'due_at ASC',
    );
    return rows.map(FarmingTask.fromMap).toList();
  }

  @override
  Future<List<FarmingTask>> listByOwner(
    String ownerId, {
    TaskStatus? status,
    TaskPriority? priority,
  }) async {
    final List<String> clauses = <String>[];
    final List<Object?> args = <Object?>[];
    if (status != null) {
      clauses.add('status = ?');
      args.add(status.value);
    }
    if (priority != null) {
      clauses.add('priority = ?');
      args.add(priority.value);
    }

    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.farmingTasks,
      ownerId: ownerId,
      extraWhere: clauses.isEmpty ? null : clauses.join(' AND '),
      extraArgs: args,
      orderBy: 'due_at ASC',
    );
    return rows.map(FarmingTask.fromMap).toList();
  }

  @override
  Future<List<FarmingTask>> searchByOwner(String ownerId, String query) async {
    final String pattern = '%${query.trim()}%';
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.farmingTasks,
      ownerId: ownerId,
      extraWhere: 'title LIKE ? OR description LIKE ? OR category LIKE ?',
      extraArgs: <Object?>[pattern, pattern, pattern],
      orderBy: 'due_at ASC',
    );
    return rows.map(FarmingTask.fromMap).toList();
  }

  @override
  Future<FarmingTask> updateTask(FarmingTask task) async {
    final int updated = await updateWithSync(
      table: DbTables.farmingTasks,
      entity: task,
    );
    if (updated == 0) {
      throw AppDatabaseException(
        'FarmingTask ${task.id} not found for owner ${task.ownerId}.',
      );
    }
    return (await findById(task.id, ownerId: task.ownerId)) ?? task;
  }

  @override
  Future<void> deleteTask(String taskId, {required String ownerId}) async {
    await softDeleteWithSync(
      table: DbTables.farmingTasks,
      id: taskId,
      ownerId: ownerId,
    );
  }
}
