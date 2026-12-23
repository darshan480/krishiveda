import 'package:sqflite/sqflite.dart';

import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/finance_model.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [FinanceRepository] using precision-safe integer
/// paise for expenses and income.
class SqliteFinanceRepository extends SqliteBaseRepository
    implements FinanceRepository {
  const SqliteFinanceRepository(super.databaseService);

  @override
  Future<ExpenseRecord> createExpense(ExpenseRecord expense) async {
    await insertWithSync(table: DbTables.expenseRecords, entity: expense);
    return expense;
  }

  @override
  Future<ExpenseRecord?> findExpenseById(
    String expenseId, {
    required String ownerId,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.expenseRecords,
      id: expenseId,
      ownerId: ownerId,
    );
    return row == null ? null : ExpenseRecord.fromMap(row);
  }

  @override
  Future<List<ExpenseRecord>> listExpensesByFarm(
    String farmId, {
    required String ownerId,
    String? category,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.expenseRecords,
      ownerId: ownerId,
      extraWhere: category == null ? 'farm_id = ?' : 'farm_id = ? AND category = ?',
      extraArgs: category == null
          ? <Object?>[farmId]
          : <Object?>[farmId, category],
      orderBy: 'incurred_at DESC',
    );
    return rows.map(ExpenseRecord.fromMap).toList();
  }

  @override
  Future<List<ExpenseRecord>> listExpensesByOwner(String ownerId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.expenseRecords,
      ownerId: ownerId,
      orderBy: 'incurred_at DESC',
    );
    return rows.map(ExpenseRecord.fromMap).toList();
  }

  @override
  Future<ExpenseRecord> updateExpense(ExpenseRecord expense) async {
    final int updated = await updateWithSync(
      table: DbTables.expenseRecords,
      entity: expense,
    );
    if (updated == 0) {
      throw AppDatabaseException(
        'ExpenseRecord ${expense.id} not found for owner ${expense.ownerId}.',
      );
    }
    return (await findExpenseById(expense.id, ownerId: expense.ownerId)) ??
        expense;
  }

  @override
  Future<void> deleteExpense(
    String expenseId, {
    required String ownerId,
  }) async {
    await softDeleteWithSync(
      table: DbTables.expenseRecords,
      id: expenseId,
      ownerId: ownerId,
    );
  }

  @override
  Future<IncomeRecord> createIncome(IncomeRecord income) async {
    await insertWithSync(table: DbTables.incomeRecords, entity: income);
    return income;
  }

  @override
  Future<IncomeRecord?> findIncomeById(
    String incomeId, {
    required String ownerId,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.incomeRecords,
      id: incomeId,
      ownerId: ownerId,
    );
    return row == null ? null : IncomeRecord.fromMap(row);
  }

  @override
  Future<List<IncomeRecord>> listIncomeByFarm(
    String farmId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.incomeRecords,
      ownerId: ownerId,
      extraWhere: 'farm_id = ?',
      extraArgs: <Object?>[farmId],
      orderBy: 'received_at DESC',
    );
    return rows.map(IncomeRecord.fromMap).toList();
  }

  @override
  Future<List<IncomeRecord>> listIncomeByOwner(String ownerId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.incomeRecords,
      ownerId: ownerId,
      orderBy: 'received_at DESC',
    );
    return rows.map(IncomeRecord.fromMap).toList();
  }

  @override
  Future<IncomeRecord> updateIncome(IncomeRecord income) async {
    final int updated = await updateWithSync(
      table: DbTables.incomeRecords,
      entity: income,
    );
    if (updated == 0) {
      throw AppDatabaseException(
        'IncomeRecord ${income.id} not found for owner ${income.ownerId}.',
      );
    }
    return (await findIncomeById(income.id, ownerId: income.ownerId)) ?? income;
  }

  @override
  Future<void> deleteIncome(
    String incomeId, {
    required String ownerId,
  }) async {
    await softDeleteWithSync(
      table: DbTables.incomeRecords,
      id: incomeId,
      ownerId: ownerId,
    );
  }

  @override
  Future<int> totalExpensesPaiseByFarm(
    String farmId, {
    required String ownerId,
  }) async {
    return _sumPaiseByFarm(
      table: DbTables.expenseRecords,
      farmId: farmId,
      ownerId: ownerId,
    );
  }

  @override
  Future<int> totalIncomePaiseByFarm(
    String farmId, {
    required String ownerId,
  }) async {
    return _sumPaiseByFarm(
      table: DbTables.incomeRecords,
      farmId: farmId,
      ownerId: ownerId,
    );
  }

  Future<int> _sumPaiseByFarm({
    required String table,
    required String farmId,
    required String ownerId,
  }) async {
    final Database db = await databaseService.database;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_paise), 0) AS total '
      'FROM $table '
      'WHERE farm_id = ? AND ${DbColumns.ownerId} = ? AND ${DbColumns.isDeleted} = 0',
      <Object?>[farmId, ownerId],
    );
    return (rows.first['total'] as int?) ?? 0;
  }
}
