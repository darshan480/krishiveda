import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../../core/utils/area_converter.dart';
import '../models/farm_model.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [FarmRepository] supporting multiple farms per owner.
class SqliteFarmRepository extends SqliteBaseRepository
    implements FarmRepository {
  const SqliteFarmRepository(super.databaseService);

  @override
  Future<Farm> createFarm(Farm farm) async {
    await insertWithSync(table: DbTables.farms, entity: farm);
    return farm;
  }

  @override
  Future<Farm?> findById(String farmId, {required String ownerId}) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.farms,
      id: farmId,
      ownerId: ownerId,
    );
    return row == null ? null : Farm.fromMap(row);
  }

  @override
  Future<List<Farm>> listByOwner(String ownerId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.farms,
      ownerId: ownerId,
      orderBy: 'is_archived ASC, name ASC',
    );
    return rows.map(Farm.fromMap).toList();
  }

  @override
  Future<List<Farm>> searchByOwner(String ownerId, String query) async {
    final String pattern = '%${query.trim()}%';
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.farms,
      ownerId: ownerId,
      extraWhere: 'name LIKE ? OR location_name LIKE ? OR district LIKE ?',
      extraArgs: <Object?>[pattern, pattern, pattern],
      orderBy: 'is_archived ASC, name ASC',
    );
    return rows.map(Farm.fromMap).toList();
  }

  @override
  Future<Farm> updateFarm(Farm farm) async {
    final int updated = await updateWithSync(table: DbTables.farms, entity: farm);
    if (updated == 0) {
      throw AppDatabaseException(
        'Farm ${farm.id} not found for owner ${farm.ownerId}.',
      );
    }
    return (await findById(farm.id, ownerId: farm.ownerId)) ?? farm;
  }

  @override
  Future<void> deleteFarm(String farmId, {required String ownerId}) async {
    await softDeleteWithSync(
      table: DbTables.farms,
      id: farmId,
      ownerId: ownerId,
    );
  }
}

/// SQLite implementation of [PlotRepository] enforcing farm ownership and
/// combined plot area validation across units.
class SqlitePlotRepository extends SqliteBaseRepository
    implements PlotRepository {
  const SqlitePlotRepository(super.databaseService);

  Future<void> _validatePlotAgainstFarm(
    FarmPlot plot, {
    String? excludingPlotId,
  }) async {
    final Map<String, Object?>? farmRow = await findRowByIdScoped(
      table: DbTables.farms,
      id: plot.farmId,
      ownerId: plot.ownerId,
    );
    if (farmRow == null) {
      throw const AppDatabaseException(
        'Parent farm not found for the authenticated owner.',
      );
    }

    if (plot.isArchived) return;

    final Farm farm = Farm.fromMap(farmRow);
    final List<FarmPlot> existingPlots = await listByFarm(
      plot.farmId,
      ownerId: plot.ownerId,
    );

    double totalPlotSqMeters = AreaConverter.toSqMeters(plot.area, plot.areaUnit);
    for (final FarmPlot existing in existingPlots) {
      if (existing.id == excludingPlotId || existing.isArchived) continue;
      totalPlotSqMeters +=
          AreaConverter.toSqMeters(existing.area, existing.areaUnit);
    }

    final double farmSqMeters =
        AreaConverter.toSqMeters(farm.totalArea, farm.areaUnit);
    if (totalPlotSqMeters > farmSqMeters + 0.01) {
      throw ValidationException(
        'Combined plot area exceeds total farm area (${farm.totalArea} ${farm.areaUnit}).',
        field: 'area',
      );
    }
  }

  @override
  Future<FarmPlot> createPlot(FarmPlot plot) async {
    plot.validate();
    await _validatePlotAgainstFarm(plot);
    await insertWithSync(table: DbTables.farmPlots, entity: plot);
    return plot;
  }

  @override
  Future<FarmPlot?> findById(String plotId, {required String ownerId}) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.farmPlots,
      id: plotId,
      ownerId: ownerId,
    );
    return row == null ? null : FarmPlot.fromMap(row);
  }

  @override
  Future<List<FarmPlot>> listByFarm(
    String farmId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.farmPlots,
      ownerId: ownerId,
      extraWhere: 'farm_id = ?',
      extraArgs: <Object?>[farmId],
      orderBy: 'is_archived ASC, name ASC',
    );
    return rows.map(FarmPlot.fromMap).toList();
  }

  @override
  Future<List<FarmPlot>> listByOwner(String ownerId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.farmPlots,
      ownerId: ownerId,
      orderBy: 'is_archived ASC, name ASC',
    );
    return rows.map(FarmPlot.fromMap).toList();
  }

  @override
  Future<FarmPlot> updatePlot(FarmPlot plot) async {
    plot.validate();
    await _validatePlotAgainstFarm(plot, excludingPlotId: plot.id);
    final int updated = await updateWithSync(
      table: DbTables.farmPlots,
      entity: plot,
    );
    if (updated == 0) {
      throw AppDatabaseException(
        'Plot ${plot.id} not found for owner ${plot.ownerId}.',
      );
    }
    return (await findById(plot.id, ownerId: plot.ownerId)) ?? plot;
  }

  @override
  Future<void> deletePlot(String plotId, {required String ownerId}) async {
    await softDeleteWithSync(
      table: DbTables.farmPlots,
      id: plotId,
      ownerId: ownerId,
    );
  }
}
