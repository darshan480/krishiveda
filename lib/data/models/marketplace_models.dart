import 'base_entity.dart';

/// Agricultural produce listing created by a farmer or authorized seller.
class ProduceListing extends SyncableEntity {
  ProduceListing({
    super.id,
    required super.ownerId,
    this.farmId,
    required this.cropName,
    this.variety,
    required this.quantityKg,
    this.unitName = 'kg',
    required this.pricePerKgPaise,
    this.qualityGrade,
    this.locationName,
    DateTime? harvestDate,
    DateTime? availableFrom,
    this.description,
    this.photoPath,
    this.status = 'draft',
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  })  : harvestDate = harvestDate?.toUtc(),
        availableFrom = availableFrom?.toUtc();

  final String? farmId;
  final String cropName;
  final String? variety;
  final double quantityKg;
  final String unitName;
  final int pricePerKgPaise;
  final String? qualityGrade;
  final String? locationName;
  final DateTime? harvestDate;
  final DateTime? availableFrom;
  final String? description;
  final String? photoPath;
  final String status;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(cropName, 'cropName');
    ModelCodec.requirePositive(quantityKg, 'quantityKg');
    ModelCodec.requireNonNegativeInt(pricePerKgPaise, 'pricePerKgPaise');
  }

  ProduceListing copyWith({
    String? cropName,
    String? variety,
    double? quantityKg,
    String? unitName,
    int? pricePerKgPaise,
    String? qualityGrade,
    String? locationName,
    DateTime? harvestDate,
    DateTime? availableFrom,
    String? description,
    String? photoPath,
    String? status,
    SyncStatus? syncStatus,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return ProduceListing(
      id: id,
      ownerId: ownerId,
      farmId: farmId,
      cropName: cropName ?? this.cropName,
      variety: variety ?? this.variety,
      quantityKg: quantityKg ?? this.quantityKg,
      unitName: unitName ?? this.unitName,
      pricePerKgPaise: pricePerKgPaise ?? this.pricePerKgPaise,
      qualityGrade: qualityGrade ?? this.qualityGrade,
      locationName: locationName ?? this.locationName,
      harvestDate: harvestDate ?? this.harvestDate,
      availableFrom: availableFrom ?? this.availableFrom,
      description: description ?? this.description,
      photoPath: photoPath ?? this.photoPath,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt,
      version: version ?? this.version,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'crop_name': cropName.trim(),
        'variety': variety?.trim(),
        'quantity_kg': quantityKg,
        'unit_name': unitName.trim(),
        'price_per_kg_paise': pricePerKgPaise,
        'quality_grade': qualityGrade?.trim(),
        'location_name': locationName?.trim(),
        'harvest_date': ModelCodec.toNullableUtcIso(harvestDate),
        'available_from': ModelCodec.toNullableUtcIso(availableFrom),
        'description': description?.trim(),
        'photo_path': photoPath?.trim(),
        'status': status.trim(),
      };

  factory ProduceListing.fromMap(Map<String, Object?> map) {
    return ProduceListing(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id'] as String?,
      cropName: map['crop_name']! as String,
      variety: map['variety'] as String?,
      quantityKg: (map['quantity_kg']! as num).toDouble(),
      unitName: (map['unit_name'] as String?) ?? 'kg',
      pricePerKgPaise: map['price_per_kg_paise']! as int,
      qualityGrade: map['quality_grade'] as String?,
      locationName: map['location_name'] as String?,
      harvestDate: ModelCodec.parseNullableUtc(map['harvest_date']),
      availableFrom: ModelCodec.parseNullableUtc(map['available_from']),
      description: map['description'] as String?,
      photoPath: map['photo_path'] as String?,
      status: (map['status'] as String?) ?? 'draft',
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Buyer purchase or waste collection requirement.
class BuyerRequirement extends SyncableEntity {
  BuyerRequirement({
    super.id,
    required super.ownerId,
    required this.commodityName,
    required this.quantityKg,
    this.maxPricePerKgPaise,
    this.locationName,
    this.isWasteRequirement = false,
    this.status = 'open',
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String commodityName;
  final double quantityKg;
  final int? maxPricePerKgPaise;
  final String? locationName;
  final bool isWasteRequirement;
  final String status;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(commodityName, 'commodityName');
    ModelCodec.requirePositive(quantityKg, 'quantityKg');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'commodity_name': commodityName.trim(),
        'quantity_kg': quantityKg,
        'max_price_per_kg_paise': maxPricePerKgPaise,
        'location_name': locationName?.trim(),
        'is_waste_requirement': ModelCodec.boolToInt(isWasteRequirement),
        'status': status.trim(),
      };

  factory BuyerRequirement.fromMap(Map<String, Object?> map) {
    return BuyerRequirement(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      commodityName: map['commodity_name']! as String,
      quantityKg: (map['quantity_kg']! as num).toDouble(),
      maxPricePerKgPaise: map['max_price_per_kg_paise'] as int?,
      locationName: map['location_name'] as String?,
      isWasteRequirement: ModelCodec.intToBool(map['is_waste_requirement']),
      status: (map['status'] as String?) ?? 'open',
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Agricultural equipment rental listing.
class EquipmentListing extends SyncableEntity {
  EquipmentListing({
    super.id,
    required super.ownerId,
    required this.equipmentName,
    required this.category,
    required this.hourlyRatePaise,
    this.locationName,
    this.isAvailable = true,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String equipmentName;
  final String category;
  final int hourlyRatePaise;
  final String? locationName;
  final bool isAvailable;

  EquipmentListing copyWith({
    String? equipmentName,
    String? category,
    int? hourlyRatePaise,
    String? locationName,
    bool? isAvailable,
  }) {
    return EquipmentListing(
      id: id,
      ownerId: ownerId,
      equipmentName: equipmentName ?? this.equipmentName,
      category: category ?? this.category,
      hourlyRatePaise: hourlyRatePaise ?? this.hourlyRatePaise,
      locationName: locationName ?? this.locationName,
      isAvailable: isAvailable ?? this.isAvailable,
      syncStatus: syncStatus,
      lastSyncedAt: lastSyncedAt,
      version: version,
      isDeleted: isDeleted,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(equipmentName, 'equipmentName');
    ModelCodec.requireNonEmpty(category, 'category');
    ModelCodec.requireNonNegativeInt(hourlyRatePaise, 'hourlyRatePaise');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'equipment_name': equipmentName.trim(),
        'category': category.trim(),
        'hourly_rate_paise': hourlyRatePaise,
        'location_name': locationName?.trim(),
        'is_available': ModelCodec.boolToInt(isAvailable),
      };

  factory EquipmentListing.fromMap(Map<String, Object?> map) {
    return EquipmentListing(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      equipmentName: map['equipment_name']! as String,
      category: map['category']! as String,
      hourlyRatePaise: map['hourly_rate_paise']! as int,
      locationName: map['location_name'] as String?,
      isAvailable: ModelCodec.intToBool(map['is_available'], fallback: true),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Cold storage facility listing.
class ColdStorageListing extends SyncableEntity {
  ColdStorageListing({
    super.id,
    required super.ownerId,
    required this.facilityName,
    required this.availableCapacityTons,
    required this.ratePerQuintalDayPaise,
    required this.locationName,
    this.temperatureRangeC,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String facilityName;
  final double availableCapacityTons;
  final int ratePerQuintalDayPaise;
  final String locationName;
  final String? temperatureRangeC;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(facilityName, 'facilityName');
    ModelCodec.requireNonEmpty(locationName, 'locationName');
    ModelCodec.requirePositive(availableCapacityTons, 'availableCapacityTons');
    ModelCodec.requireNonNegativeInt(
      ratePerQuintalDayPaise,
      'ratePerQuintalDayPaise',
    );
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'facility_name': facilityName.trim(),
        'available_capacity_tons': availableCapacityTons,
        'rate_per_quintal_day_paise': ratePerQuintalDayPaise,
        'location_name': locationName.trim(),
        'temperature_range_c': temperatureRangeC?.trim(),
      };

  factory ColdStorageListing.fromMap(Map<String, Object?> map) {
    return ColdStorageListing(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      facilityName: map['facility_name']! as String,
      availableCapacityTons:
          (map['available_capacity_tons']! as num).toDouble(),
      ratePerQuintalDayPaise: map['rate_per_quintal_day_paise']! as int,
      locationName: map['location_name']! as String,
      temperatureRangeC: map['temperature_range_c'] as String?,
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Lifecycle-validated inquiry/request for produce, waste, equipment, storage,
/// or worker hiring.
class MarketplaceRequest extends SyncableEntity {
  MarketplaceRequest({
    super.id,
    required super.ownerId,
    required this.listingType,
    required this.listingId,
    required this.requesterId,
    this.offeredAmountPaise,
    this.quantityKg,
    this.requiresUserApproval = true,
    this.status = 'pending',
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String listingType;
  final String listingId;
  final String requesterId;
  final int? offeredAmountPaise;
  final double? quantityKg;
  final bool requiresUserApproval;
  final String status;

  static const Map<String, Set<String>> allowedTransitions =
      <String, Set<String>>{
    'pending': <String>{'accepted', 'rejected', 'cancelled'},
    'accepted': <String>{'completed', 'cancelled'},
    'rejected': <String>{},
    'cancelled': <String>{},
    'completed': <String>{},
  };

  bool canTransitionTo(String nextStatus) =>
      allowedTransitions[status]?.contains(nextStatus) ?? false;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(listingType, 'listingType');
    ModelCodec.requireUuid(listingId, 'listingId');
    ModelCodec.requireUuid(requesterId, 'requesterId');
  }

  MarketplaceRequest copyWith({
    String? status,
    int? version,
    DateTime? updatedAt,
  }) {
    return MarketplaceRequest(
      id: id,
      ownerId: ownerId,
      listingType: listingType,
      listingId: listingId,
      requesterId: requesterId,
      offeredAmountPaise: offeredAmountPaise,
      quantityKg: quantityKg,
      requiresUserApproval: requiresUserApproval,
      status: status ?? this.status,
      syncStatus: syncStatus,
      lastSyncedAt: lastSyncedAt,
      version: version ?? this.version,
      isDeleted: isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'listing_type': listingType.trim(),
        'listing_id': listingId,
        'requester_id': requesterId,
        'offered_amount_paise': offeredAmountPaise,
        'quantity_kg': quantityKg,
        'requires_user_approval': ModelCodec.boolToInt(requiresUserApproval),
        'status': status.trim(),
      };

  factory MarketplaceRequest.fromMap(Map<String, Object?> map) {
    return MarketplaceRequest(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      listingType: map['listing_type']! as String,
      listingId: map['listing_id']! as String,
      requesterId: map['requester_id']! as String,
      offeredAmountPaise: map['offered_amount_paise'] as int?,
      quantityKg: (map['quantity_kg'] as num?)?.toDouble(),
      requiresUserApproval:
          ModelCodec.intToBool(map['requires_user_approval'], fallback: true),
      status: (map['status'] as String?) ?? 'pending',
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}
