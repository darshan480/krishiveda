import 'base_entity.dart';

/// Precision-safe farm expense record storing INR values in integer paise.
class ExpenseRecord extends SyncableEntity {
  ExpenseRecord({
    super.id,
    required super.ownerId,
    required this.farmId,
    this.plotId,
    this.cropRecordId,
    required this.category,
    required this.description,
    required this.amountPaise,
    this.currencyCode = 'INR',
    required DateTime incurredAt,
    this.paymentMethod,
    this.notes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : incurredAt = incurredAt.toUtc();

  final String farmId;
  final String? plotId;
  final String? cropRecordId;
  final String category;
  final String description;
  final int amountPaise;
  final String currencyCode;
  final DateTime incurredAt;
  final String? paymentMethod;
  final String? notes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(farmId, 'farmId');
    ModelCodec.requireNonEmpty(category, 'category');
    ModelCodec.requireNonEmpty(description, 'description');
    ModelCodec.requireNonNegativeInt(amountPaise, 'amountPaise');
    ModelCodec.requireNonEmpty(currencyCode, 'currencyCode');
  }

  ExpenseRecord copyWith({
    String? category,
    String? description,
    int? amountPaise,
    DateTime? incurredAt,
    String? paymentMethod,
    String? notes,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return ExpenseRecord(
      id: id,
      ownerId: ownerId,
      farmId: farmId,
      plotId: plotId,
      cropRecordId: cropRecordId,
      category: category ?? this.category,
      description: description ?? this.description,
      amountPaise: amountPaise ?? this.amountPaise,
      currencyCode: currencyCode,
      incurredAt: incurredAt ?? this.incurredAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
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
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'plot_id': plotId,
        'crop_record_id': cropRecordId,
        'category': category.trim(),
        'description': description.trim(),
        'amount_paise': amountPaise,
        'currency_code': currencyCode.trim(),
        'incurred_at': ModelCodec.toUtcIso(incurredAt),
        'payment_method': paymentMethod?.trim(),
        'notes': notes?.trim(),
      };

  factory ExpenseRecord.fromMap(Map<String, Object?> map) {
    return ExpenseRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id']! as String,
      plotId: map['plot_id'] as String?,
      cropRecordId: map['crop_record_id'] as String?,
      category: map['category']! as String,
      description: map['description']! as String,
      amountPaise: map['amount_paise']! as int,
      currencyCode: (map['currency_code'] as String?) ?? 'INR',
      incurredAt: ModelCodec.parseUtc(map['incurred_at']),
      paymentMethod: map['payment_method'] as String?,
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

/// Precision-safe farm income record storing INR values in integer paise.
class IncomeRecord extends SyncableEntity {
  IncomeRecord({
    super.id,
    required super.ownerId,
    required this.farmId,
    this.cropRecordId,
    required this.sourceType,
    required this.description,
    this.quantityKg,
    required this.amountPaise,
    this.currencyCode = 'INR',
    required DateTime receivedAt,
    this.buyerName,
    this.notes,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : receivedAt = receivedAt.toUtc();

  final String farmId;
  final String? cropRecordId;
  final String sourceType;
  final String description;
  final double? quantityKg;
  final int amountPaise;
  final String currencyCode;
  final DateTime receivedAt;
  final String? buyerName;
  final String? notes;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(farmId, 'farmId');
    ModelCodec.requireNonEmpty(sourceType, 'sourceType');
    ModelCodec.requireNonEmpty(description, 'description');
    ModelCodec.requireNonNegativeInt(amountPaise, 'amountPaise');
    ModelCodec.requireNonEmpty(currencyCode, 'currencyCode');
  }

  IncomeRecord copyWith({
    String? sourceType,
    String? description,
    double? quantityKg,
    int? amountPaise,
    DateTime? receivedAt,
    String? buyerName,
    String? notes,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return IncomeRecord(
      id: id,
      ownerId: ownerId,
      farmId: farmId,
      cropRecordId: cropRecordId,
      sourceType: sourceType ?? this.sourceType,
      description: description ?? this.description,
      quantityKg: quantityKg ?? this.quantityKg,
      amountPaise: amountPaise ?? this.amountPaise,
      currencyCode: currencyCode,
      receivedAt: receivedAt ?? this.receivedAt,
      buyerName: buyerName ?? this.buyerName,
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
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'crop_record_id': cropRecordId,
        'source_type': sourceType.trim(),
        'description': description.trim(),
        'quantity_kg': quantityKg,
        'amount_paise': amountPaise,
        'currency_code': currencyCode.trim(),
        'received_at': ModelCodec.toUtcIso(receivedAt),
        'buyer_name': buyerName?.trim(),
        'notes': notes?.trim(),
      };

  factory IncomeRecord.fromMap(Map<String, Object?> map) {
    return IncomeRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id']! as String,
      cropRecordId: map['crop_record_id'] as String?,
      sourceType: map['source_type']! as String,
      description: map['description']! as String,
      quantityKg: (map['quantity_kg'] as num?)?.toDouble(),
      amountPaise: map['amount_paise']! as int,
      currencyCode: (map['currency_code'] as String?) ?? 'INR',
      receivedAt: ModelCodec.parseUtc(map['received_at']),
      buyerName: map['buyer_name'] as String?,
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

/// Loan contract model (Phase 4+ Finance & Risk Agent workflows).
class LoanRecord extends SyncableEntity {
  LoanRecord({
    super.id,
    required super.ownerId,
    this.farmId,
    required this.lenderName,
    required this.loanPurpose,
    required this.principalPaise,
    required this.outstandingPaise,
    required this.interestRateBps,
    required this.tenureMonths,
    required DateTime disbursedAt,
    this.status = 'active',
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : disbursedAt = disbursedAt.toUtc();

  final String? farmId;
  final String lenderName;
  final String loanPurpose;
  final int principalPaise;
  final int outstandingPaise;
  final int interestRateBps;
  final int tenureMonths;
  final DateTime disbursedAt;
  final String status;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(lenderName, 'lenderName');
    ModelCodec.requireNonEmpty(loanPurpose, 'loanPurpose');
    ModelCodec.requireNonNegativeInt(principalPaise, 'principalPaise');
    ModelCodec.requireNonNegativeInt(outstandingPaise, 'outstandingPaise');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'lender_name': lenderName.trim(),
        'loan_purpose': loanPurpose.trim(),
        'principal_paise': principalPaise,
        'outstanding_paise': outstandingPaise,
        'interest_rate_bps': interestRateBps,
        'tenure_months': tenureMonths,
        'disbursed_at': ModelCodec.toUtcIso(disbursedAt),
        'status': status.trim(),
      };
}
