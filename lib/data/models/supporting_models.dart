import 'base_entity.dart';

/// Shared notification contract for Phase 3+ Smart Notification Center.
class NotificationRecord extends SyncableEntity {
  NotificationRecord({
    super.id,
    required super.ownerId,
    required this.userId,
    required this.title,
    required this.body,
    this.category = 'general',
    this.isRead = false,
    this.isVoiceAlert = false,
    DateTime? scheduledAt,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : scheduledAt = scheduledAt?.toUtc();

  final String userId;
  final String title;
  final String body;
  final String category;
  final bool isRead;
  final bool isVoiceAlert;
  final DateTime? scheduledAt;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
    ModelCodec.requireNonEmpty(title, 'title');
    ModelCodec.requireNonEmpty(body, 'body');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'title': title.trim(),
        'body': body.trim(),
        'category': category.trim(),
        'is_read': ModelCodec.boolToInt(isRead),
        'is_voice_alert': ModelCodec.boolToInt(isVoiceAlert),
        'scheduled_at': ModelCodec.toNullableUtcIso(scheduledAt),
      };

  factory NotificationRecord.fromMap(Map<String, Object?> map) {
    return NotificationRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      userId: map['user_id']! as String,
      title: map['title']! as String,
      body: map['body']! as String,
      category: (map['category'] as String?) ?? 'general',
      isRead: ModelCodec.intToBool(map['is_read']),
      isVoiceAlert: ModelCodec.intToBool(map['is_voice_alert']),
      scheduledAt: ModelCodec.parseNullableUtc(map['scheduled_at']),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Shared contract for cached weather data with explicit staleness metadata.
class WeatherCache {
  WeatherCache({
    required this.id,
    this.farmId,
    required this.locationKey,
    this.temperatureC,
    this.humidityPct,
    this.rainfallMm,
    required this.forecastJson,
    required DateTime fetchedAt,
    required DateTime expiresAt,
    this.isDemoData = false,
    required this.ownerId,
  })  : fetchedAt = fetchedAt.toUtc(),
        expiresAt = expiresAt.toUtc();

  final String id;
  final String? farmId;
  final String locationKey;
  final double? temperatureC;
  final double? humidityPct;
  final double? rainfallMm;
  final String forecastJson;
  final DateTime fetchedAt;
  final DateTime expiresAt;
  final bool isDemoData;
  final String ownerId;

  bool isStaleAt(DateTime nowUtc) => nowUtc.toUtc().isAfter(expiresAt);

  factory WeatherCache.fromMap(Map<String, Object?> map) {
    return WeatherCache(
      id: map['id']! as String,
      farmId: map['farm_id'] as String?,
      locationKey: map['location_key']! as String,
      temperatureC: (map['temperature_c'] as num?)?.toDouble(),
      humidityPct: (map['humidity_pct'] as num?)?.toDouble(),
      rainfallMm: (map['rainfall_mm'] as num?)?.toDouble(),
      forecastJson: map['forecast_json']! as String,
      fetchedAt: ModelCodec.parseUtc(map['fetched_at']),
      expiresAt: ModelCodec.parseUtc(map['expires_at']),
      isDemoData: ModelCodec.intToBool(map['is_demo_data']),
      ownerId: map['owner_id']! as String,
    );
  }
}

/// Shared contract for Waste-to-Wealth marketplace listings (Phase 4 & 9).
class WasteListing extends SyncableEntity {
  WasteListing({
    super.id,
    required super.ownerId,
    this.farmId,
    this.cropRecordId,
    this.title,
    required this.wasteType,
    required this.reusePathway,
    required this.quantityKg,
    this.unitName = 'kg',
    this.recoverableQuantity,
    this.wasteCondition,
    this.contaminationStatus = 'unknown',
    this.pricePaise = 0,
    this.locationName,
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
  }) : availableFrom = availableFrom?.toUtc();

  final String? farmId;
  final String? cropRecordId;
  final String? title;
  final String wasteType;
  final String reusePathway;
  final double quantityKg;
  final String unitName;
  final double? recoverableQuantity;
  final String? wasteCondition;
  final String contaminationStatus;
  final int pricePaise;
  final String? locationName;
  final DateTime? availableFrom;
  final String? description;
  final String? photoPath;
  final String status;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(wasteType, 'wasteType');
    ModelCodec.requireNonEmpty(reusePathway, 'reusePathway');
    ModelCodec.requirePositive(quantityKg, 'quantityKg');
    ModelCodec.requireNonNegativeInt(pricePaise, 'pricePaise');
    if (recoverableQuantity != null &&
        (recoverableQuantity! < 0 || recoverableQuantity! > quantityKg + 0.0001)) {
      throw const FormatException(
        'recoverableQuantity cannot exceed total quantityKg.',
      );
    }
  }

  WasteListing copyWith({
    String? title,
    String? wasteType,
    String? reusePathway,
    double? quantityKg,
    String? unitName,
    double? recoverableQuantity,
    String? wasteCondition,
    String? contaminationStatus,
    int? pricePaise,
    String? locationName,
    DateTime? availableFrom,
    String? description,
    String? photoPath,
    String? status,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return WasteListing(
      id: id,
      ownerId: ownerId,
      farmId: farmId,
      cropRecordId: cropRecordId,
      title: title ?? this.title,
      wasteType: wasteType ?? this.wasteType,
      reusePathway: reusePathway ?? this.reusePathway,
      quantityKg: quantityKg ?? this.quantityKg,
      unitName: unitName ?? this.unitName,
      recoverableQuantity: recoverableQuantity ?? this.recoverableQuantity,
      wasteCondition: wasteCondition ?? this.wasteCondition,
      contaminationStatus: contaminationStatus ?? this.contaminationStatus,
      pricePaise: pricePaise ?? this.pricePaise,
      locationName: locationName ?? this.locationName,
      availableFrom: availableFrom ?? this.availableFrom,
      description: description ?? this.description,
      photoPath: photoPath ?? this.photoPath,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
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
        'crop_record_id': cropRecordId,
        'title': title?.trim(),
        'waste_type': wasteType.trim(),
        'reuse_pathway': reusePathway.trim(),
        'quantity_kg': quantityKg,
        'unit_name': unitName.trim(),
        'recoverable_quantity': recoverableQuantity,
        'waste_condition': wasteCondition?.trim(),
        'contamination_status': contaminationStatus.trim(),
        'price_paise': pricePaise,
        'location_name': locationName?.trim(),
        'available_from': ModelCodec.toNullableUtcIso(availableFrom),
        'description': description?.trim(),
        'photo_path': photoPath?.trim(),
        'status': status.trim(),
      };

  factory WasteListing.fromMap(Map<String, Object?> map) {
    return WasteListing(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id'] as String?,
      cropRecordId: map['crop_record_id'] as String?,
      title: map['title'] as String?,
      wasteType: map['waste_type']! as String,
      reusePathway: map['reuse_pathway']! as String,
      quantityKg: (map['quantity_kg']! as num).toDouble(),
      unitName: (map['unit_name'] as String?) ?? 'kg',
      recoverableQuantity: (map['recoverable_quantity'] as num?)?.toDouble(),
      wasteCondition: map['waste_condition'] as String?,
      contaminationStatus: (map['contamination_status'] as String?) ?? 'unknown',
      pricePaise: (map['price_paise'] as int?) ?? 0,
      locationName: map['location_name'] as String?,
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
