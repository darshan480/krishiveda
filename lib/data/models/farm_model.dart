import '../../core/errors/database_exceptions.dart';
import 'base_entity.dart';

/// Represents a physical farm owned by a user (supports multiple farms/farmer).
class Farm extends SyncableEntity {
  Farm({
    super.id,
    required super.ownerId,
    required this.name,
    required this.locationName,
    this.district,
    this.state,
    this.latitude,
    this.longitude,
    required this.totalArea,
    this.areaUnit = 'acre',
    this.farmingMethod,
    this.ownershipType,
    this.photoPath,
    this.soilType,
    this.primaryWaterSource,
    this.notes,
    this.isArchived = false,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String name;
  final String locationName;
  final String? district;
  final String? state;
  final double? latitude;
  final double? longitude;
  final double totalArea;
  final String areaUnit;
  final String? farmingMethod;
  final String? ownershipType;
  final String? photoPath;
  final String? soilType;
  final String? primaryWaterSource;
  final String? notes;
  final bool isArchived;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(name, 'name');
    ModelCodec.requireNonEmpty(locationName, 'locationName');
    ModelCodec.requirePositive(totalArea, 'totalArea');
    ModelCodec.requireNonEmpty(areaUnit, 'areaUnit');
    if (latitude != null && (latitude! < -90 || latitude! > 90)) {
      throw const ValidationException(
        'latitude must be between -90 and 90.',
        field: 'latitude',
      );
    }
    if (longitude != null && (longitude! < -180 || longitude! > 180)) {
      throw const ValidationException(
        'longitude must be between -180 and 180.',
        field: 'longitude',
      );
    }
  }

  Farm copyWith({
    String? name,
    String? locationName,
    String? district,
    String? state,
    double? latitude,
    double? longitude,
    double? totalArea,
    String? areaUnit,
    String? farmingMethod,
    String? ownershipType,
    String? photoPath,
    String? soilType,
    String? primaryWaterSource,
    String? notes,
    bool? isArchived,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return Farm(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      locationName: locationName ?? this.locationName,
      district: district ?? this.district,
      state: state ?? this.state,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      totalArea: totalArea ?? this.totalArea,
      areaUnit: areaUnit ?? this.areaUnit,
      farmingMethod: farmingMethod ?? this.farmingMethod,
      ownershipType: ownershipType ?? this.ownershipType,
      photoPath: photoPath ?? this.photoPath,
      soilType: soilType ?? this.soilType,
      primaryWaterSource: primaryWaterSource ?? this.primaryWaterSource,
      notes: notes ?? this.notes,
      isArchived: isArchived ?? this.isArchived,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      version: version ?? this.version,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toMap() {
    return <String, Object?>{
      ...syncColumnsToMap(),
      'name': name.trim(),
      'location_name': locationName.trim(),
      'district': district?.trim(),
      'state': state?.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'total_area': totalArea,
      'area_unit': areaUnit.trim(),
      'farming_method': farmingMethod?.trim(),
      'ownership_type': ownershipType?.trim(),
      'photo_path': photoPath?.trim(),
      'soil_type': soilType?.trim(),
      'primary_water_source': primaryWaterSource?.trim(),
      'notes': notes?.trim(),
      'is_archived': ModelCodec.boolToInt(isArchived),
    };
  }

  factory Farm.fromMap(Map<String, Object?> map) {
    return Farm(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      name: map['name']! as String,
      locationName: map['location_name']! as String,
      district: map['district'] as String?,
      state: map['state'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      totalArea: (map['total_area']! as num).toDouble(),
      areaUnit: (map['area_unit'] as String?) ?? 'acre',
      farmingMethod: map['farming_method'] as String?,
      ownershipType: map['ownership_type'] as String?,
      photoPath: map['photo_path'] as String?,
      soilType: map['soil_type'] as String?,
      primaryWaterSource: map['primary_water_source'] as String?,
      notes: map['notes'] as String?,
      isArchived: ModelCodec.intToBool(map['is_archived']),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Individual land plot within a [Farm] supporting soil NPK, pH, and irrigation.
class FarmPlot extends SyncableEntity {
  FarmPlot({
    super.id,
    required super.ownerId,
    required this.farmId,
    required this.name,
    required this.area,
    this.areaUnit = 'acre',
    this.soilType,
    this.soilPh,
    this.nitrogenKgHa,
    this.phosphorusKgHa,
    this.potassiumKgHa,
    this.irrigationMethod,
    this.latitude,
    this.longitude,
    this.notes,
    this.isArchived = false,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String farmId;
  final String name;
  final double area;
  final String areaUnit;
  final String? soilType;
  final double? soilPh;
  final double? nitrogenKgHa;
  final double? phosphorusKgHa;
  final double? potassiumKgHa;
  final String? irrigationMethod;
  final double? latitude;
  final double? longitude;
  final String? notes;
  final bool isArchived;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(farmId, 'farmId');
    ModelCodec.requireNonEmpty(name, 'name');
    ModelCodec.requirePositive(area, 'area');
    ModelCodec.requireNonEmpty(areaUnit, 'areaUnit');
    ModelCodec.validateOptionalPh(soilPh, 'soilPh');
  }

  FarmPlot copyWith({
    String? name,
    double? area,
    String? areaUnit,
    String? soilType,
    double? soilPh,
    double? nitrogenKgHa,
    double? phosphorusKgHa,
    double? potassiumKgHa,
    String? irrigationMethod,
    double? latitude,
    double? longitude,
    String? notes,
    bool? isArchived,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return FarmPlot(
      id: id,
      ownerId: ownerId,
      farmId: farmId,
      name: name ?? this.name,
      area: area ?? this.area,
      areaUnit: areaUnit ?? this.areaUnit,
      soilType: soilType ?? this.soilType,
      soilPh: soilPh ?? this.soilPh,
      nitrogenKgHa: nitrogenKgHa ?? this.nitrogenKgHa,
      phosphorusKgHa: phosphorusKgHa ?? this.phosphorusKgHa,
      potassiumKgHa: potassiumKgHa ?? this.potassiumKgHa,
      irrigationMethod: irrigationMethod ?? this.irrigationMethod,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      notes: notes ?? this.notes,
      isArchived: isArchived ?? this.isArchived,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      version: version ?? this.version,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toMap() {
    return <String, Object?>{
      ...syncColumnsToMap(),
      'farm_id': farmId,
      'name': name.trim(),
      'area': area,
      'area_unit': areaUnit.trim(),
      'soil_type': soilType?.trim(),
      'soil_ph': soilPh,
      'nitrogen_kg_ha': nitrogenKgHa,
      'phosphorus_kg_ha': phosphorusKgHa,
      'potassium_kg_ha': potassiumKgHa,
      'irrigation_method': irrigationMethod?.trim(),
      'latitude': latitude,
      'longitude': longitude,
      'notes': notes?.trim(),
      'is_archived': ModelCodec.boolToInt(isArchived),
    };
  }

  factory FarmPlot.fromMap(Map<String, Object?> map) {
    return FarmPlot(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id']! as String,
      name: map['name']! as String,
      area: (map['area']! as num).toDouble(),
      areaUnit: (map['area_unit'] as String?) ?? 'acre',
      soilType: map['soil_type'] as String?,
      soilPh: (map['soil_ph'] as num?)?.toDouble(),
      nitrogenKgHa: (map['nitrogen_kg_ha'] as num?)?.toDouble(),
      phosphorusKgHa: (map['phosphorus_kg_ha'] as num?)?.toDouble(),
      potassiumKgHa: (map['potassium_kg_ha'] as num?)?.toDouble(),
      irrigationMethod: map['irrigation_method'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      notes: map['notes'] as String?,
      isArchived: ModelCodec.intToBool(map['is_archived']),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Shared soil test profile linked to a farm and optional plot.
class SoilProfile extends SyncableEntity {
  SoilProfile({
    super.id,
    required super.ownerId,
    required this.farmId,
    this.plotId,
    required this.soilType,
    this.ph,
    this.organicCarbonPct,
    this.moisturePct,
    this.nitrogenKgHa,
    this.phosphorusKgHa,
    this.potassiumKgHa,
    DateTime? testedAt,
    this.sourceNotes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : testedAt = testedAt?.toUtc();

  final String farmId;
  final String? plotId;
  final String soilType;
  final double? ph;
  final double? organicCarbonPct;
  final double? moisturePct;
  final double? nitrogenKgHa;
  final double? phosphorusKgHa;
  final double? potassiumKgHa;
  final DateTime? testedAt;
  final String? sourceNotes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(farmId, 'farmId');
    ModelCodec.requireNonEmpty(soilType, 'soilType');
    ModelCodec.validateOptionalPh(ph, 'ph');
    for (final (double? v, String f) in <(double?, String)>[
      (organicCarbonPct, 'organicCarbonPct'),
      (moisturePct, 'moisturePct'),
      (nitrogenKgHa, 'nitrogenKgHa'),
      (phosphorusKgHa, 'phosphorusKgHa'),
      (potassiumKgHa, 'potassiumKgHa'),
    ]) {
      if (v != null && (v.isNaN || v < 0)) {
        throw ValidationException('$f cannot be negative.', field: f);
      }
    }
    if (moisturePct != null && moisturePct! > 100) {
      throw const ValidationException(
        'moisturePct cannot exceed 100.',
        field: 'moisturePct',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'plot_id': plotId,
        'soil_type': soilType.trim(),
        'ph': ph,
        'organic_carbon_pct': organicCarbonPct,
        'moisture_pct': moisturePct,
        'nitrogen_kg_ha': nitrogenKgHa,
        'phosphorus_kg_ha': phosphorusKgHa,
        'potassium_kg_ha': potassiumKgHa,
        'tested_at': ModelCodec.toNullableUtcIso(testedAt),
        'source_notes': sourceNotes?.trim(),
      };

  factory SoilProfile.fromMap(Map<String, Object?> map) {
    return SoilProfile(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id']! as String,
      plotId: map['plot_id'] as String?,
      soilType: map['soil_type']! as String,
      ph: (map['ph'] as num?)?.toDouble(),
      organicCarbonPct: (map['organic_carbon_pct'] as num?)?.toDouble(),
      moisturePct: (map['moisture_pct'] as num?)?.toDouble(),
      nitrogenKgHa: (map['nitrogen_kg_ha'] as num?)?.toDouble(),
      phosphorusKgHa: (map['phosphorus_kg_ha'] as num?)?.toDouble(),
      potassiumKgHa: (map['potassium_kg_ha'] as num?)?.toDouble(),
      testedAt: ModelCodec.parseNullableUtc(map['tested_at']),
      sourceNotes: map['source_notes'] as String?,
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Farm water source record.
class WaterSource extends SyncableEntity {
  WaterSource({
    super.id,
    required super.ownerId,
    required this.farmId,
    required this.sourceType,
    this.availabilityStatus = 'seasonal',
    this.capacityLiters,
    this.waterQualityNotes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String farmId;
  final String sourceType;
  final String availabilityStatus;
  final double? capacityLiters;
  final String? waterQualityNotes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(farmId, 'farmId');
    ModelCodec.requireNonEmpty(sourceType, 'sourceType');
    if (capacityLiters != null && capacityLiters! < 0) {
      throw const ValidationException(
        'capacityLiters cannot be negative.',
        field: 'capacityLiters',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'source_type': sourceType.trim(),
        'availability_status': availabilityStatus.trim(),
        'capacity_liters': capacityLiters,
        'water_quality_notes': waterQualityNotes?.trim(),
      };

  factory WaterSource.fromMap(Map<String, Object?> map) {
    return WaterSource(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id']! as String,
      sourceType: map['source_type']! as String,
      availabilityStatus: (map['availability_status'] as String?) ?? 'seasonal',
      capacityLiters: (map['capacity_liters'] as num?)?.toDouble(),
      waterQualityNotes: map['water_quality_notes'] as String?,
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Irrigation profile linked to a farm and optional plot/water source.
class IrrigationProfile extends SyncableEntity {
  IrrigationProfile({
    super.id,
    required super.ownerId,
    required this.farmId,
    this.plotId,
    this.waterSourceId,
    required this.method,
    this.efficiencyPct,
    DateTime? lastIrrigatedAt,
    DateTime? plannedIrrigationAt,
    this.waterUsageLiters,
    this.notes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  })  : lastIrrigatedAt = lastIrrigatedAt?.toUtc(),
        plannedIrrigationAt = plannedIrrigationAt?.toUtc();

  final String farmId;
  final String? plotId;
  final String? waterSourceId;
  final String method;
  final double? efficiencyPct;
  final DateTime? lastIrrigatedAt;
  final DateTime? plannedIrrigationAt;
  final double? waterUsageLiters;
  final String? notes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(farmId, 'farmId');
    ModelCodec.requireNonEmpty(method, 'method');
    if (waterUsageLiters != null && waterUsageLiters! < 0) {
      throw const ValidationException(
        'waterUsageLiters cannot be negative.',
        field: 'waterUsageLiters',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'plot_id': plotId,
        'water_source_id': waterSourceId,
        'method': method.trim(),
        'efficiency_pct': efficiencyPct,
        'last_irrigated_at': ModelCodec.toNullableUtcIso(lastIrrigatedAt),
        'planned_irrigation_at':
            ModelCodec.toNullableUtcIso(plannedIrrigationAt),
        'water_usage_liters': waterUsageLiters,
        'notes': notes?.trim(),
      };

  factory IrrigationProfile.fromMap(Map<String, Object?> map) {
    return IrrigationProfile(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id']! as String,
      plotId: map['plot_id'] as String?,
      waterSourceId: map['water_source_id'] as String?,
      method: map['method']! as String,
      efficiencyPct: (map['efficiency_pct'] as num?)?.toDouble(),
      lastIrrigatedAt: ModelCodec.parseNullableUtc(map['last_irrigated_at']),
      plannedIrrigationAt:
          ModelCodec.parseNullableUtc(map['planned_irrigation_at']),
      waterUsageLiters: (map['water_usage_liters'] as num?)?.toDouble(),
      notes: map['notes'] as String?,
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}
