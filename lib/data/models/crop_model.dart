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
  }

  CropRecord copyWith({
    String? cropName,
    String? variety,
    DateTime? sowingDate,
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
    this.symptoms,
    DateTime? detectedAt,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : detectedAt = (detectedAt ?? DateTime.now()).toUtc();

  final String cropRecordId;
  final String diseaseName;
  final String severity;
  final double? confidenceScore;
  final String detectionSource;
  final String? symptoms;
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
        'symptoms': symptoms?.trim(),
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
      symptoms: map['symptoms'] as String?,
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
