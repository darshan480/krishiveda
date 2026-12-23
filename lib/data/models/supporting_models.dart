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
}

/// Shared contract for produce & Waste-to-Wealth marketplace listings (Phase 4).
class WasteListing extends SyncableEntity {
  WasteListing({
    super.id,
    required super.ownerId,
    this.farmId,
    required this.wasteType,
    required this.reusePathway,
    required this.quantityKg,
    this.pricePaise = 0,
    this.locationName,
    this.status = 'active',
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String? farmId;
  final String wasteType;
  final String reusePathway;
  final double quantityKg;
  final int pricePaise;
  final String? locationName;
  final String status;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(wasteType, 'wasteType');
    ModelCodec.requireNonEmpty(reusePathway, 'reusePathway');
    ModelCodec.requirePositive(quantityKg, 'quantityKg');
    ModelCodec.requireNonNegativeInt(pricePaise, 'pricePaise');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'waste_type': wasteType.trim(),
        'reuse_pathway': reusePathway.trim(),
        'quantity_kg': quantityKg,
        'price_paise': pricePaise,
        'location_name': locationName?.trim(),
        'status': status.trim(),
      };
}
