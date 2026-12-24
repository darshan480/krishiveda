import '../../core/errors/database_exceptions.dart';
import 'base_entity.dart';

/// Active or historical crop lifecycle record bound to a [Farm] and [FarmPlot].
class CropRecord extends SyncableEntity {
  CropRecord({
    super.id,
    required super.ownerId,
    required this.farmId,
    required this.plotId,
    this.cropId,
    required this.cropName,
    this.variety,
    required DateTime sowingDate,
    this.cultivatedArea,
    this.areaUnit = 'acre',
    this.season = 'kharif',
    this.growthStage = 'seedling',
    DateTime? expectedHarvestDate,
    DateTime? actualHarvestDate,
    this.soilConditionSummary,
    this.previousCropName,
    this.historicalYieldKg,
    this.estimatedYieldKg,
    this.status = 'active',
    this.notes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  })  : sowingDate = sowingDate.toUtc(),
        expectedHarvestDate = expectedHarvestDate?.toUtc(),
        actualHarvestDate = actualHarvestDate?.toUtc();

  final String farmId;
  final String plotId;
  final String? cropId;
  final String cropName;
  final String? variety;
  final DateTime sowingDate;
  final double? cultivatedArea;
  final String areaUnit;
  final String season;
  final String growthStage;
  final DateTime? expectedHarvestDate;
  final DateTime? actualHarvestDate;
  final String? soilConditionSummary;
  final String? previousCropName;
  final double? historicalYieldKg;
  final double? estimatedYieldKg;
  final String status;
  final String? notes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(farmId, 'farmId');
    ModelCodec.requireUuid(plotId, 'plotId');
    ModelCodec.requireNonEmpty(cropName, 'cropName');
    ModelCodec.requireNonEmpty(growthStage, 'growthStage');
    ModelCodec.requireNonEmpty(status, 'status');
    ModelCodec.requireNonEmpty(season, 'season');
    if (cultivatedArea != null && cultivatedArea! <= 0) {
      throw const ValidationException(
        'cultivatedArea must be greater than zero.',
        field: 'cultivatedArea',
      );
    }
    if (expectedHarvestDate != null &&
        expectedHarvestDate!.isBefore(sowingDate)) {
      throw const ValidationException(
        'Expected harvest date cannot be earlier than sowing date.',
        field: 'expectedHarvestDate',
      );
    }
    if (estimatedYieldKg != null && estimatedYieldKg! < 0) {
      throw const ValidationException(
        'estimatedYieldKg cannot be negative.',
        field: 'estimatedYieldKg',
      );
    }
  }

  CropRecord copyWith({
    String? cropName,
    String? variety,
    DateTime? sowingDate,
    double? cultivatedArea,
    String? areaUnit,
    String? season,
    String? growthStage,
    DateTime? expectedHarvestDate,
    DateTime? actualHarvestDate,
    String? soilConditionSummary,
    String? previousCropName,
    double? historicalYieldKg,
    double? estimatedYieldKg,
    String? status,
    String? notes,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return CropRecord(
      id: id,
      ownerId: ownerId,
      farmId: farmId,
      plotId: plotId,
      cropId: cropId,
      cropName: cropName ?? this.cropName,
      variety: variety ?? this.variety,
      sowingDate: sowingDate ?? this.sowingDate,
      cultivatedArea: cultivatedArea ?? this.cultivatedArea,
      areaUnit: areaUnit ?? this.areaUnit,
      season: season ?? this.season,
      growthStage: growthStage ?? this.growthStage,
      expectedHarvestDate: expectedHarvestDate ?? this.expectedHarvestDate,
      actualHarvestDate: actualHarvestDate ?? this.actualHarvestDate,
      soilConditionSummary: soilConditionSummary ?? this.soilConditionSummary,
      previousCropName: previousCropName ?? this.previousCropName,
      historicalYieldKg: historicalYieldKg ?? this.historicalYieldKg,
      estimatedYieldKg: estimatedYieldKg ?? this.estimatedYieldKg,
      status: status ?? this.status,
      notes: notes ?? this.notes,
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
      'plot_id': plotId,
      'crop_id': cropId,
      'crop_name': cropName.trim(),
      'variety': variety?.trim(),
      'sowing_date': ModelCodec.toUtcIso(sowingDate),
      'cultivated_area': cultivatedArea,
      'area_unit': areaUnit.trim(),
      'season': season.trim(),
      'growth_stage': growthStage.trim(),
      'expected_harvest_date': ModelCodec.toNullableUtcIso(expectedHarvestDate),
      'actual_harvest_date': ModelCodec.toNullableUtcIso(actualHarvestDate),
      'soil_condition_summary': soilConditionSummary?.trim(),
      'previous_crop_name': previousCropName?.trim(),
      'historical_yield_kg': historicalYieldKg,
      'estimated_yield_kg': estimatedYieldKg,
      'status': status.trim(),
      'notes': notes?.trim(),
    };
  }

  factory CropRecord.fromMap(Map<String, Object?> map) {
    return CropRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id']! as String,
      plotId: map['plot_id']! as String,
      cropId: map['crop_id'] as String?,
      cropName: map['crop_name']! as String,
      variety: map['variety'] as String?,
      sowingDate: ModelCodec.parseUtc(map['sowing_date']),
      cultivatedArea: (map['cultivated_area'] as num?)?.toDouble(),
      areaUnit: (map['area_unit'] as String?) ?? 'acre',
      season: (map['season'] as String?) ?? 'kharif',
      growthStage: (map['growth_stage'] as String?) ?? 'seedling',
      expectedHarvestDate:
          ModelCodec.parseNullableUtc(map['expected_harvest_date']),
      actualHarvestDate: ModelCodec.parseNullableUtc(map['actual_harvest_date']),
      soilConditionSummary: map['soil_condition_summary'] as String?,
      previousCropName: map['previous_crop_name'] as String?,
      historicalYieldKg: (map['historical_yield_kg'] as num?)?.toDouble(),
      estimatedYieldKg: (map['estimated_yield_kg'] as num?)?.toDouble(),
      status: (map['status'] as String?) ?? 'active',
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

/// Crop growth observation recorded by the farmer.
class CropGrowthRecord extends SyncableEntity {
  CropGrowthRecord({
    super.id,
    required super.ownerId,
    required this.cropRecordId,
    required this.growthStage,
    this.plantCondition,
    this.healthScore,
    this.heightCm,
    this.photoPath,
    DateTime? observedAt,
    this.notes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : observedAt = (observedAt ?? DateTime.now()).toUtc();

  final String cropRecordId;
  final String growthStage;
  final String? plantCondition;
  final double? healthScore;
  final double? heightCm;
  final String? photoPath;
  final DateTime observedAt;
  final String? notes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(cropRecordId, 'cropRecordId');
    ModelCodec.requireNonEmpty(growthStage, 'growthStage');
    if (heightCm != null && heightCm! < 0) {
      throw const ValidationException(
        'heightCm cannot be negative.',
        field: 'heightCm',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'crop_record_id': cropRecordId,
        'growth_stage': growthStage.trim(),
        'plant_condition': plantCondition?.trim(),
        'health_score': healthScore,
        'height_cm': heightCm,
        'photo_path': photoPath?.trim(),
        'observed_at': ModelCodec.toUtcIso(observedAt),
        'notes': notes?.trim(),
      };

  factory CropGrowthRecord.fromMap(Map<String, Object?> map) {
    return CropGrowthRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      cropRecordId: map['crop_record_id']! as String,
      growthStage: map['growth_stage']! as String,
      plantCondition: map['plant_condition'] as String?,
      healthScore: (map['health_score'] as num?)?.toDouble(),
      heightCm: (map['height_cm'] as num?)?.toDouble(),
      photoPath: map['photo_path'] as String?,
      observedAt: ModelCodec.parseUtc(map['observed_at']),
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

/// Crop disease observation linked to a [CropRecord].
class CropDiseaseRecord extends SyncableEntity {
  CropDiseaseRecord({
    super.id,
    required super.ownerId,
    required this.cropRecordId,
    required this.diseaseName,
    this.severity = 'moderate',
    this.confidenceScore,
    this.detectionSource = 'manual',
    this.diagnosisStatus = 'farmer_reported',
    this.affectedArea,
    this.symptoms,
    this.photoPath,
    this.recoveryStatus = 'active',
    DateTime? followUpAt,
    DateTime? detectedAt,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  })  : followUpAt = followUpAt?.toUtc(),
        detectedAt = (detectedAt ?? DateTime.now()).toUtc();

  final String cropRecordId;
  final String diseaseName;
  final String severity;
  final double? confidenceScore;
  final String detectionSource;
  final String diagnosisStatus;
  final String? affectedArea;
  final String? symptoms;
  final String? photoPath;
  final String recoveryStatus;
  final DateTime? followUpAt;
  final DateTime detectedAt;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(cropRecordId, 'cropRecordId');
    ModelCodec.requireNonEmpty(diseaseName, 'diseaseName');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'crop_record_id': cropRecordId,
        'disease_name': diseaseName.trim(),
        'severity': severity.trim(),
        'confidence_score': confidenceScore,
        'detection_source': detectionSource.trim(),
        'diagnosis_status': diagnosisStatus.trim(),
        'affected_area': affectedArea?.trim(),
        'symptoms': symptoms?.trim(),
        'photo_path': photoPath?.trim(),
        'recovery_status': recoveryStatus.trim(),
        'follow_up_at': ModelCodec.toNullableUtcIso(followUpAt),
        'detected_at': ModelCodec.toUtcIso(detectedAt),
      };

  factory CropDiseaseRecord.fromMap(Map<String, Object?> map) {
    return CropDiseaseRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      cropRecordId: map['crop_record_id']! as String,
      diseaseName: map['disease_name']! as String,
      severity: (map['severity'] as String?) ?? 'moderate',
      confidenceScore: (map['confidence_score'] as num?)?.toDouble(),
      detectionSource: (map['detection_source'] as String?) ?? 'manual',
      diagnosisStatus: (map['diagnosis_status'] as String?) ?? 'farmer_reported',
      affectedArea: map['affected_area'] as String?,
      symptoms: map['symptoms'] as String?,
      photoPath: map['photo_path'] as String?,
      recoveryStatus: (map['recovery_status'] as String?) ?? 'active',
      followUpAt: ModelCodec.parseNullableUtc(map['follow_up_at']),
      detectedAt: ModelCodec.parseUtc(map['detected_at']),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Fertilizer, pesticide, or organic treatment applied to a [CropRecord].
class CropTreatmentRecord extends SyncableEntity {
  CropTreatmentRecord({
    super.id,
    required super.ownerId,
    required this.cropRecordId,
    this.diseaseRecordId,
    required this.treatmentType,
    required this.inputName,
    this.dosage,
    DateTime? appliedAt,
    this.notes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : appliedAt = (appliedAt ?? DateTime.now()).toUtc();

  final String cropRecordId;
  final String? diseaseRecordId;
  final String treatmentType;
  final String inputName;
  final String? dosage;
  final DateTime appliedAt;
  final String? notes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(cropRecordId, 'cropRecordId');
    ModelCodec.requireNonEmpty(treatmentType, 'treatmentType');
    ModelCodec.requireNonEmpty(inputName, 'inputName');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'crop_record_id': cropRecordId,
        'disease_record_id': diseaseRecordId,
        'treatment_type': treatmentType.trim(),
        'input_name': inputName.trim(),
        'dosage': dosage?.trim(),
        'applied_at': ModelCodec.toUtcIso(appliedAt),
        'notes': notes?.trim(),
      };

  factory CropTreatmentRecord.fromMap(Map<String, Object?> map) {
    return CropTreatmentRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      cropRecordId: map['crop_record_id']! as String,
      diseaseRecordId: map['disease_record_id'] as String?,
      treatmentType: map['treatment_type']! as String,
      inputName: map['input_name']! as String,
      dosage: map['dosage'] as String?,
      appliedAt: ModelCodec.parseUtc(map['applied_at']),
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

/// Harvest outcome record enforcing marketable + waste <= harvested quantity.
class HarvestRecord extends SyncableEntity {
  HarvestRecord({
    super.id,
    required super.ownerId,
    required this.cropRecordId,
    required DateTime harvestedAt,
    required this.quantityKg,
    this.unitName = 'kg',
    this.expectedYieldKg,
    this.marketableQuantity,
    this.recoverableWasteKg = 0,
    this.unusableWasteKg = 0,
    this.qualityGrade,
    this.notes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : harvestedAt = harvestedAt.toUtc();

  final String cropRecordId;
  final DateTime harvestedAt;
  final double quantityKg;
  final String unitName;
  final double? expectedYieldKg;
  final double? marketableQuantity;
  final double recoverableWasteKg;
  final double unusableWasteKg;
  final String? qualityGrade;
  final String? notes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(cropRecordId, 'cropRecordId');
    ModelCodec.requirePositive(quantityKg, 'quantityKg');
    if ((marketableQuantity ?? 0) < 0 ||
        recoverableWasteKg < 0 ||
        unusableWasteKg < 0) {
      throw const ValidationException(
        'Harvested breakdown quantities cannot be negative.',
        field: 'marketableQuantity',
      );
    }
    final double sum =
        (marketableQuantity ?? 0) + recoverableWasteKg + unusableWasteKg;
    if (sum > quantityKg + 0.0001) {
      throw const ValidationException(
        'Marketable produce and waste quantities cannot exceed harvested quantity.',
        field: 'quantityKg',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'crop_record_id': cropRecordId,
        'harvested_at': ModelCodec.toUtcIso(harvestedAt),
        'quantity_kg': quantityKg,
        'unit_name': unitName.trim(),
        'expected_yield_kg': expectedYieldKg,
        'marketable_quantity': marketableQuantity,
        'recoverable_waste_kg': recoverableWasteKg,
        'unusable_waste_kg': unusableWasteKg,
        'quality_grade': qualityGrade?.trim(),
        'waste_kg': recoverableWasteKg + unusableWasteKg,
        'notes': notes?.trim(),
      };

  factory HarvestRecord.fromMap(Map<String, Object?> map) {
    return HarvestRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      cropRecordId: map['crop_record_id']! as String,
      harvestedAt: ModelCodec.parseUtc(map['harvested_at']),
      quantityKg: (map['quantity_kg']! as num).toDouble(),
      unitName: (map['unit_name'] as String?) ?? 'kg',
      expectedYieldKg: (map['expected_yield_kg'] as num?)?.toDouble(),
      marketableQuantity: (map['marketable_quantity'] as num?)?.toDouble(),
      recoverableWasteKg:
          (map['recoverable_waste_kg'] as num?)?.toDouble() ?? 0,
      unusableWasteKg: (map['unusable_waste_kg'] as num?)?.toDouble() ?? 0,
      qualityGrade: map['quality_grade'] as String?,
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
