import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/farm_model.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [SoilAndWaterRepository] with strict farm ownership
/// checks and atomic sync queue recording.
class SqliteSoilAndWaterRepository extends SqliteBaseRepository
    implements SoilAndWaterRepository {
  const SqliteSoilAndWaterRepository(super.databaseService);

  Future<void> _verifyFarmOwnership(String farmId, String ownerId) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.farms,
      id: farmId,
      ownerId: ownerId,
    );
    if (row == null) {
      throw const AppDatabaseException(
        'Farm not found for authenticated owner.',
      );
    }
  }

  @override
  Future<SoilProfile> saveSoilProfile(SoilProfile profile) async {
    profile.validate();
    await _verifyFarmOwnership(profile.farmId, profile.ownerId);
    final Map<String, Object?>? existing = await findRowByIdScoped(
      table: DbTables.soilProfiles,
      id: profile.id,
      ownerId: profile.ownerId,
    );
    if (existing == null) {
      await insertWithSync(table: DbTables.soilProfiles, entity: profile);
      return profile;
    }
    await updateWithSync(table: DbTables.soilProfiles, entity: profile);
    return profile;
  }

  @override
  Future<List<SoilProfile>> listSoilProfilesByFarm(
    String farmId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.soilProfiles,
      ownerId: ownerId,
      extraWhere: 'farm_id = ?',
      extraArgs: <Object?>[farmId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(SoilProfile.fromMap).toList();
  }

  @override
  Future<WaterSource> saveWaterSource(WaterSource source) async {
    source.validate();
    await _verifyFarmOwnership(source.farmId, source.ownerId);
    final Map<String, Object?>? existing = await findRowByIdScoped(
      table: DbTables.waterSources,
      id: source.id,
      ownerId: source.ownerId,
    );
    if (existing == null) {
      await insertWithSync(table: DbTables.waterSources, entity: source);
      return source;
    }
    await updateWithSync(table: DbTables.waterSources, entity: source);
    return source;
  }

  @override
  Future<List<WaterSource>> listWaterSourcesByFarm(
    String farmId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.waterSources,
      ownerId: ownerId,
      extraWhere: 'farm_id = ?',
      extraArgs: <Object?>[farmId],
      orderBy: 'created_at DESC',
    );
    return rows.map(WaterSource.fromMap).toList();
  }

  @override
  Future<IrrigationProfile> saveIrrigationProfile(
    IrrigationProfile profile,
  ) async {
    profile.validate();
    await _verifyFarmOwnership(profile.farmId, profile.ownerId);
    final Map<String, Object?>? existing = await findRowByIdScoped(
      table: DbTables.irrigationProfiles,
      id: profile.id,
      ownerId: profile.ownerId,
    );
    if (existing == null) {
      await insertWithSync(
        table: DbTables.irrigationProfiles,
        entity: profile,
      );
      return profile;
    }
    await updateWithSync(table: DbTables.irrigationProfiles, entity: profile);
    return profile;
  }

  @override
  Future<List<IrrigationProfile>> listIrrigationProfilesByFarm(
    String farmId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.irrigationProfiles,
      ownerId: ownerId,
      extraWhere: 'farm_id = ?',
      extraArgs: <Object?>[farmId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(IrrigationProfile.fromMap).toList();
  }
}
