import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/crop_model.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [CropRepository] covering crop records, disease
/// observations, and treatments.
class SqliteCropRepository extends SqliteBaseRepository
    implements CropRepository {
  const SqliteCropRepository(super.databaseService);

  @override
  Future<CropRecord> createCropRecord(CropRecord record) async {
    await insertWithSync(table: DbTables.cropRecords, entity: record);
    return record;
  }

  @override
  Future<CropRecord?> findById(
    String cropRecordId, {
    required String ownerId,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.cropRecords,
      id: cropRecordId,
      ownerId: ownerId,
    );
    return row == null ? null : CropRecord.fromMap(row);
  }

  @override
  Future<List<CropRecord>> listByFarm(
    String farmId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.cropRecords,
      ownerId: ownerId,
      extraWhere: 'farm_id = ?',
      extraArgs: <Object?>[farmId],
      orderBy: 'sowing_date DESC',
    );
    return rows.map(CropRecord.fromMap).toList();
  }

  @override
  Future<List<CropRecord>> listByPlot(
    String plotId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.cropRecords,
      ownerId: ownerId,
      extraWhere: 'plot_id = ?',
      extraArgs: <Object?>[plotId],
      orderBy: 'sowing_date DESC',
    );
    return rows.map(CropRecord.fromMap).toList();
  }

  @override
  Future<List<CropRecord>> listByOwner(
    String ownerId, {
    String? status,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.cropRecords,
      ownerId: ownerId,
      extraWhere: status == null ? null : 'status = ?',
      extraArgs: status == null ? const <Object?>[] : <Object?>[status],
      orderBy: 'sowing_date DESC',
    );
    return rows.map(CropRecord.fromMap).toList();
  }

  @override
  Future<List<CropRecord>> searchByOwner(String ownerId, String query) async {
    final String pattern = '%${query.trim()}%';
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.cropRecords,
      ownerId: ownerId,
      extraWhere: 'crop_name LIKE ? OR variety LIKE ?',
      extraArgs: <Object?>[pattern, pattern],
      orderBy: 'sowing_date DESC',
    );
    return rows.map(CropRecord.fromMap).toList();
  }

  @override
  Future<CropRecord> updateCropRecord(CropRecord record) async {
    final int updated = await updateWithSync(
      table: DbTables.cropRecords,
      entity: record,
    );
    if (updated == 0) {
      throw AppDatabaseException(
        'CropRecord ${record.id} not found for owner ${record.ownerId}.',
      );
    }
    return (await findById(record.id, ownerId: record.ownerId)) ?? record;
  }

  @override
  Future<void> deleteCropRecord(
    String cropRecordId, {
    required String ownerId,
  }) async {
    await softDeleteWithSync(
      table: DbTables.cropRecords,
      id: cropRecordId,
      ownerId: ownerId,
    );
  }

  @override
  Future<CropDiseaseRecord> addDiseaseRecord(CropDiseaseRecord record) async {
    await insertWithSync(table: DbTables.cropDiseaseRecords, entity: record);
    return record;
  }

  @override
  Future<List<CropDiseaseRecord>> listDiseasesForCrop(
    String cropRecordId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.cropDiseaseRecords,
      ownerId: ownerId,
      extraWhere: 'crop_record_id = ?',
      extraArgs: <Object?>[cropRecordId],
      orderBy: 'detected_at DESC',
    );
    return rows.map(CropDiseaseRecord.fromMap).toList();
  }

  @override
  Future<CropTreatmentRecord> addTreatmentRecord(
    CropTreatmentRecord record,
  ) async {
    await insertWithSync(table: DbTables.cropTreatmentRecords, entity: record);
    return record;
  }

  @override
  Future<List<CropTreatmentRecord>> listTreatmentsForCrop(
    String cropRecordId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.cropTreatmentRecords,
      ownerId: ownerId,
      extraWhere: 'crop_record_id = ?',
      extraArgs: <Object?>[cropRecordId],
      orderBy: 'applied_at DESC',
    );
    return rows.map(CropTreatmentRecord.fromMap).toList();
  }
}
