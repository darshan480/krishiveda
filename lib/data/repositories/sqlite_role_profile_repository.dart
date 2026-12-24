import '../../core/database/database_constants.dart';
import '../models/base_entity.dart';
import '../models/role_profiles.dart';
import '../models/user_model.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// Unified SQLite repository for all 7 role-specific profile extensions.
///
/// Reuses [SqliteBaseRepository] helpers so every role profile enforces
/// `owner_id` isolation and atomic sync queue recording.
class SqliteRoleProfileRepository extends SqliteBaseRepository
    implements RoleProfileRepository {
  const SqliteRoleProfileRepository(super.databaseService);

  Future<T?> _getProfile<T>({
    required String table,
    required String userId,
    required T Function(Map<String, Object?>) fromMap,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: table,
      ownerId: userId,
      extraWhere: 'user_id = ?',
      extraArgs: <Object?>[userId],
    );
    return rows.isEmpty ? null : fromMap(rows.first);
  }

  Future<T> _saveProfile<T extends SyncableEntity>({
    required String table,
    required T entity,
    required String userId,
    required T? Function() existingLookup,
    required T Function(T existing) mergeWithExisting,
  }) async {
    entity.validate();
    final T? existing = existingLookup();
    if (existing == null) {
      await insertWithSync(table: table, entity: entity);
      return entity;
    }
    final T merged = mergeWithExisting(existing);
    await updateWithSync(table: table, entity: merged);
    return merged;
  }

  @override
  Future<FarmerProfile?> getFarmerProfile(String userId) => _getProfile(
        table: DbTables.farmerProfiles,
        userId: userId,
        fromMap: FarmerProfile.fromMap,
      );

  @override
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile profile) async {
    final FarmerProfile? existing = await getFarmerProfile(profile.userId);
    final FarmerProfile saved = await _saveProfile(
      table: DbTables.farmerProfiles,
      entity: profile,
      userId: profile.userId,
      existingLookup: () => existing,
      mergeWithExisting: (FarmerProfile e) => FarmerProfile(
        id: e.id,
        userId: profile.userId,
        experienceYears: profile.experienceYears,
        primaryCrops: profile.primaryCrops,
        approxLandArea: profile.approxLandArea,
        landAreaUnit: profile.landAreaUnit,
        primaryFarmingType: profile.primaryFarmingType,
        district: profile.district,
        state: profile.state,
        ownerId: e.ownerId,
        version: e.version,
        createdAt: e.createdAt,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    return (await getFarmerProfile(profile.userId)) ?? saved;
  }

  @override
  Future<WorkerProfile?> getWorkerProfile(String userId) => _getProfile(
        table: DbTables.workerProfiles,
        userId: userId,
        fromMap: WorkerProfile.fromMap,
      );

  @override
  Future<WorkerProfile> saveWorkerProfile(WorkerProfile profile) async {
    final WorkerProfile? existing = await getWorkerProfile(profile.userId);
    final WorkerProfile saved = await _saveProfile(
      table: DbTables.workerProfiles,
      entity: profile,
      userId: profile.userId,
      existingLookup: () => existing,
      mergeWithExisting: (WorkerProfile e) => WorkerProfile(
        id: e.id,
        userId: profile.userId,
        skillsSummary: profile.skillsSummary,
        experienceYears: profile.experienceYears,
        dailyWagePaise: profile.dailyWagePaise,
        isAvailable: profile.isAvailable,
        preferredLocation: profile.preferredLocation,
        serviceRadiusKm: profile.serviceRadiusKm,
        ownerId: e.ownerId,
        version: e.version,
        createdAt: e.createdAt,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    return (await getWorkerProfile(profile.userId)) ?? saved;
  }

  @override
  Future<BuyerProfile?> getBuyerProfile(String userId) => _getProfile(
        table: DbTables.buyerProfiles,
        userId: userId,
        fromMap: BuyerProfile.fromMap,
      );

  @override
  Future<BuyerProfile> saveBuyerProfile(BuyerProfile profile) async {
    final BuyerProfile? existing = await getBuyerProfile(profile.userId);
    final BuyerProfile saved = await _saveProfile(
      table: DbTables.buyerProfiles,
      entity: profile,
      userId: profile.userId,
      existingLookup: () => existing,
      mergeWithExisting: (BuyerProfile e) => BuyerProfile(
        id: e.id,
        userId: profile.userId,
        businessName: profile.businessName,
        buyerCategory: profile.buyerCategory,
        preferredCommodities: profile.preferredCommodities,
        preferredLocation: profile.preferredLocation,
        approxPurchaseQty: profile.approxPurchaseQty,
        acceptsAgriWaste: profile.acceptsAgriWaste,
        ownerId: e.ownerId,
        version: e.version,
        createdAt: e.createdAt,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    return (await getBuyerProfile(profile.userId)) ?? saved;
  }

  @override
  Future<SellerProfile?> getSellerProfile(String userId) => _getProfile(
        table: DbTables.sellerProfiles,
        userId: userId,
        fromMap: SellerProfile.fromMap,
      );

  @override
  Future<SellerProfile> saveSellerProfile(SellerProfile profile) async {
    final SellerProfile? existing = await getSellerProfile(profile.userId);
    final SellerProfile saved = await _saveProfile(
      table: DbTables.sellerProfiles,
      entity: profile,
      userId: profile.userId,
      existingLookup: () => existing,
      mergeWithExisting: (SellerProfile e) => SellerProfile(
        id: e.id,
        userId: profile.userId,
        storeName: profile.storeName,
        licenseNumber: profile.licenseNumber,
        supplyCategories: profile.supplyCategories,
        serviceLocations: profile.serviceLocations,
        ownerId: e.ownerId,
        version: e.version,
        createdAt: e.createdAt,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    return (await getSellerProfile(profile.userId)) ?? saved;
  }

  @override
  Future<EquipmentProviderProfile?> getEquipmentProviderProfile(
    String userId,
  ) =>
      _getProfile(
        table: DbTables.equipmentProviderProfiles,
        userId: userId,
        fromMap: EquipmentProviderProfile.fromMap,
      );

  @override
  Future<EquipmentProviderProfile> saveEquipmentProviderProfile(
    EquipmentProviderProfile profile,
  ) async {
    final EquipmentProviderProfile? existing =
        await getEquipmentProviderProfile(profile.userId);
    final EquipmentProviderProfile saved = await _saveProfile(
      table: DbTables.equipmentProviderProfiles,
      entity: profile,
      userId: profile.userId,
      existingLookup: () => existing,
      mergeWithExisting: (EquipmentProviderProfile e) =>
          EquipmentProviderProfile(
        id: e.id,
        userId: profile.userId,
        fleetSummary: profile.fleetSummary,
        isAvailable: profile.isAvailable,
        serviceArea: profile.serviceArea,
        ownerId: e.ownerId,
        version: e.version,
        createdAt: e.createdAt,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    return (await getEquipmentProviderProfile(profile.userId)) ?? saved;
  }

  @override
  Future<ColdStorageProviderProfile?> getColdStorageProviderProfile(
    String userId,
  ) =>
      _getProfile(
        table: DbTables.coldStorageProviderProfiles,
        userId: userId,
        fromMap: ColdStorageProviderProfile.fromMap,
      );

  @override
  Future<ColdStorageProviderProfile> saveColdStorageProviderProfile(
    ColdStorageProviderProfile profile,
  ) async {
    final ColdStorageProviderProfile? existing =
        await getColdStorageProviderProfile(profile.userId);
    final ColdStorageProviderProfile saved = await _saveProfile(
      table: DbTables.coldStorageProviderProfiles,
      entity: profile,
      userId: profile.userId,
      existingLookup: () => existing,
      mergeWithExisting: (ColdStorageProviderProfile e) =>
          ColdStorageProviderProfile(
        id: e.id,
        userId: profile.userId,
        facilityName: profile.facilityName,
        totalCapacityTons: profile.totalCapacityTons,
        supportedCommodities: profile.supportedCommodities,
        facilityLocation: profile.facilityLocation,
        temperatureRangeC: profile.temperatureRangeC,
        ownerId: e.ownerId,
        version: e.version,
        createdAt: e.createdAt,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    return (await getColdStorageProviderProfile(profile.userId)) ?? saved;
  }

  @override
  Future<ExpertProfile?> getExpertProfile(String userId) => _getProfile(
        table: DbTables.expertProfiles,
        userId: userId,
        fromMap: ExpertProfile.fromMap,
      );

  @override
  Future<ExpertProfile> saveExpertProfile(ExpertProfile profile) async {
    final ExpertProfile? existing = await getExpertProfile(profile.userId);
    final ExpertProfile saved = await _saveProfile(
      table: DbTables.expertProfiles,
      entity: profile,
      userId: profile.userId,
      existingLookup: () => existing,
      mergeWithExisting: (ExpertProfile e) => ExpertProfile(
        id: e.id,
        userId: profile.userId,
        specialization: profile.specialization,
        qualification: profile.qualification,
        experienceYears: profile.experienceYears,
        languagesSpoken: profile.languagesSpoken,
        ownerId: e.ownerId,
        version: e.version,
        createdAt: e.createdAt,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    return (await getExpertProfile(profile.userId)) ?? saved;
  }
}
