import '../../core/errors/database_exceptions.dart';
import 'base_entity.dart';

/// Seller / Supplier profile linked 1:1 with [UserModel].
class SellerProfile extends SyncableEntity {
  SellerProfile({
    super.id,
    required this.userId,
    this.storeName,
    this.licenseNumber,
    this.supplyCategories,
    this.serviceLocations,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? userId);

  final String userId;
  final String? storeName;
  final String? licenseNumber;
  final String? supplyCategories;
  final String? serviceLocations;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'store_name': storeName?.trim(),
        'license_number': licenseNumber?.trim(),
        'supply_categories': supplyCategories?.trim(),
        'service_locations': serviceLocations?.trim(),
      };

  factory SellerProfile.fromMap(Map<String, Object?> map) {
    return SellerProfile(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      storeName: map['store_name'] as String?,
      licenseNumber: map['license_number'] as String?,
      supplyCategories: map['supply_categories'] as String?,
      serviceLocations: map['service_locations'] as String?,
      ownerId: map['owner_id']! as String,
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Equipment Provider profile linked 1:1 with [UserModel].
class EquipmentProviderProfile extends SyncableEntity {
  EquipmentProviderProfile({
    super.id,
    required this.userId,
    this.fleetSummary,
    this.isAvailable = true,
    this.serviceArea,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? userId);

  final String userId;
  final String? fleetSummary;
  final bool isAvailable;
  final String? serviceArea;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'fleet_summary': fleetSummary?.trim(),
        'is_available': ModelCodec.boolToInt(isAvailable),
        'service_area': serviceArea?.trim(),
      };

  factory EquipmentProviderProfile.fromMap(Map<String, Object?> map) {
    return EquipmentProviderProfile(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      fleetSummary: map['fleet_summary'] as String?,
      isAvailable: ModelCodec.intToBool(map['is_available'], fallback: true),
      serviceArea: map['service_area'] as String?,
      ownerId: map['owner_id']! as String,
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Cold Storage Provider profile linked 1:1 with [UserModel].
class ColdStorageProviderProfile extends SyncableEntity {
  ColdStorageProviderProfile({
    super.id,
    required this.userId,
    this.facilityName,
    this.totalCapacityTons,
    this.supportedCommodities,
    this.facilityLocation,
    this.temperatureRangeC,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? userId);

  final String userId;
  final String? facilityName;
  final double? totalCapacityTons;
  final String? supportedCommodities;
  final String? facilityLocation;
  final String? temperatureRangeC;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
    if (totalCapacityTons != null && totalCapacityTons! < 0) {
      throw const ValidationException(
        'totalCapacityTons cannot be negative.',
        field: 'totalCapacityTons',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'facility_name': facilityName?.trim(),
        'total_capacity_tons': totalCapacityTons,
        'supported_commodities': supportedCommodities?.trim(),
        'facility_location': facilityLocation?.trim(),
        'temperature_range_c': temperatureRangeC?.trim(),
      };

  factory ColdStorageProviderProfile.fromMap(Map<String, Object?> map) {
    return ColdStorageProviderProfile(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      facilityName: map['facility_name'] as String?,
      totalCapacityTons: (map['total_capacity_tons'] as num?)?.toDouble(),
      supportedCommodities: map['supported_commodities'] as String?,
      facilityLocation: map['facility_location'] as String?,
      temperatureRangeC: map['temperature_range_c'] as String?,
      ownerId: map['owner_id']! as String,
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Agricultural Expert profile linked 1:1 with [UserModel].
class ExpertProfile extends SyncableEntity {
  ExpertProfile({
    super.id,
    required this.userId,
    this.specialization,
    this.qualification,
    this.experienceYears,
    this.languagesSpoken,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? userId);

  final String userId;
  final String? specialization;
  final String? qualification;
  final int? experienceYears;
  final String? languagesSpoken;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
    if (experienceYears != null && experienceYears! < 0) {
      throw const ValidationException(
        'experienceYears cannot be negative.',
        field: 'experienceYears',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'specialization': specialization?.trim(),
        'qualification': qualification?.trim(),
        'experience_years': experienceYears,
        'languages_spoken': languagesSpoken?.trim(),
      };

  factory ExpertProfile.fromMap(Map<String, Object?> map) {
    return ExpertProfile(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      specialization: map['specialization'] as String?,
      qualification: map['qualification'] as String?,
      experienceYears: map['experience_years'] as int?,
      languagesSpoken: map['languages_spoken'] as String?,
      ownerId: map['owner_id']! as String,
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}
