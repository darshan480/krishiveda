import '../../core/utils/uuid_generator.dart';
import 'base_entity.dart';

/// Agricultural loan record (amounts stored in integer paise).
class LoanRecord extends SyncableEntity {
  LoanRecord({
    super.id,
    required super.ownerId,
    this.farmId,
    required this.lenderName,
    required this.purpose,
    required this.principalPaise,
    required this.interestRatePct,
    required this.tenureMonths,
    this.outstandingPaise,
    required DateTime startDate,
    this.status = 'active',
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : startDate = startDate.toUtc();

  final String? farmId;
  final String lenderName;
  final String purpose;
  final int principalPaise;
  final double interestRatePct;
  final int tenureMonths;
  final int? outstandingPaise;
  final DateTime startDate;
  final String status;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(lenderName, 'lenderName');
    ModelCodec.requireNonEmpty(purpose, 'purpose');
    ModelCodec.requireNonNegativeInt(principalPaise, 'principalPaise');
  }

  LoanRecord copyWith({
    int? outstandingPaise,
    String? status,
    int? version,
    DateTime? updatedAt,
  }) {
    return LoanRecord(
      id: id,
      ownerId: ownerId,
      farmId: farmId,
      lenderName: lenderName,
      purpose: purpose,
      principalPaise: principalPaise,
      interestRatePct: interestRatePct,
      tenureMonths: tenureMonths,
      outstandingPaise: outstandingPaise ?? this.outstandingPaise,
      startDate: startDate,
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
        'farm_id': farmId,
        'lender_name': lenderName.trim(),
        'loan_purpose': purpose.trim(),
        'principal_paise': principalPaise,
        'interest_rate_bps': (interestRatePct * 100).round(),
        'tenure_months': tenureMonths,
        'outstanding_paise': outstandingPaise ?? principalPaise,
        'disbursed_at': ModelCodec.toUtcIso(startDate),
        'status': status.trim(),
      };

  factory LoanRecord.fromMap(Map<String, Object?> map) {
    return LoanRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id'] as String?,
      lenderName: map['lender_name']! as String,
      purpose: map['loan_purpose']! as String,
      principalPaise: map['principal_paise']! as int,
      interestRatePct: ((map['interest_rate_bps']! as int) / 100.0),
      tenureMonths: map['tenure_months']! as int,
      outstandingPaise: map['outstanding_paise'] as int?,
      startDate: ModelCodec.parseUtc(map['disbursed_at']),
      status: (map['status'] as String?) ?? 'active',
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Crop insurance policy record.
class InsuranceRecord extends SyncableEntity {
  InsuranceRecord({
    super.id,
    required super.ownerId,
    this.farmId,
    this.cropRecordId,
    this.policyNumber,
    required this.providerName,
    required this.premiumPaise,
    required this.sumInsuredPaise,
    required DateTime validUntil,
    this.status = 'active',
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : validUntil = validUntil.toUtc();

  final String? farmId;
  final String? cropRecordId;
  final String? policyNumber;
  final String providerName;
  final int premiumPaise;
  final int sumInsuredPaise;
  final DateTime validUntil;
  final String status;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(providerName, 'providerName');
    ModelCodec.requireNonNegativeInt(premiumPaise, 'premiumPaise');
    ModelCodec.requireNonNegativeInt(sumInsuredPaise, 'sumInsuredPaise');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'crop_record_id': cropRecordId,
        'policy_number': policyNumber?.trim(),
        'provider_name': providerName.trim(),
        'premium_paise': premiumPaise,
        'sum_insured_paise': sumInsuredPaise,
        'valid_until': ModelCodec.toUtcIso(validUntil),
        'status': status.trim(),
      };

  factory InsuranceRecord.fromMap(Map<String, Object?> map) {
    return InsuranceRecord(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id'] as String?,
      cropRecordId: map['crop_record_id'] as String?,
      policyNumber: map['policy_number'] as String?,
      providerName: map['provider_name']! as String,
      premiumPaise: map['premium_paise']! as int,
      sumInsuredPaise: map['sum_insured_paise']! as int,
      validUntil: ModelCodec.parseUtc(map['valid_until']),
      status: (map['status'] as String?) ?? 'active',
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Verified agricultural scheme reference with explicit source & last-verified date.
class GovernmentScheme {
  GovernmentScheme({
    String? id,
    required this.schemeCode,
    required this.title,
    required this.summary,
    this.eligibilityCriteria,
    this.benefitSummary,
    this.stateScope = 'central',
    required DateTime fetchedAt,
  })  : id = id ?? UuidGenerator.v4(),
        fetchedAt = fetchedAt.toUtc();

  final String id;
  final String schemeCode;
  final String title;
  final String summary;
  final String? eligibilityCriteria;
  final String? benefitSummary;
  final String stateScope;
  final DateTime fetchedAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'scheme_code': schemeCode,
        'title': title,
        'summary': summary,
        'eligibility_criteria': eligibilityCriteria,
        'benefit_summary': benefitSummary,
        'state_scope': stateScope,
        'fetched_at': ModelCodec.toUtcIso(fetchedAt),
        'created_at': ModelCodec.toUtcIso(fetchedAt),
        'updated_at': ModelCodec.toUtcIso(fetchedAt),
      };

  factory GovernmentScheme.fromMap(Map<String, Object?> map) {
    return GovernmentScheme(
      id: map['id']! as String,
      schemeCode: map['scheme_code']! as String,
      title: map['title']! as String,
      summary: map['summary']! as String,
      eligibilityCriteria: map['eligibility_criteria'] as String?,
      benefitSummary: map['benefit_summary'] as String?,
      stateScope: (map['state_scope'] as String?) ?? 'central',
      fetchedAt: ModelCodec.parseUtc(map['fetched_at']),
    );
  }
}

/// Cached mandi commodity price record with explicit staleness metadata.
class MandiPriceCache {
  MandiPriceCache({
    String? id,
    required this.commodity,
    required this.marketName,
    this.state,
    required this.minPricePaise,
    required this.maxPricePaise,
    required this.modalPricePaise,
    this.unitName = 'quintal',
    required DateTime fetchedAt,
    required DateTime expiresAt,
    this.isDemoData = false,
  })  : id = id ?? UuidGenerator.v4(),
        fetchedAt = fetchedAt.toUtc(),
        expiresAt = expiresAt.toUtc();

  final String id;
  final String commodity;
  final String marketName;
  final String? state;
  final int minPricePaise;
  final int maxPricePaise;
  final int modalPricePaise;
  final String unitName;
  final DateTime fetchedAt;
  final DateTime expiresAt;
  final bool isDemoData;

  bool isStaleAt(DateTime nowUtc) => nowUtc.toUtc().isAfter(expiresAt);

  factory MandiPriceCache.fromMap(Map<String, Object?> map) {
    return MandiPriceCache(
      id: map['id']! as String,
      commodity: map['commodity']! as String,
      marketName: map['market_name']! as String,
      state: map['state'] as String?,
      minPricePaise: map['min_price_paise']! as int,
      maxPricePaise: map['max_price_paise']! as int,
      modalPricePaise: map['modal_price_paise']! as int,
      unitName: (map['unit_name'] as String?) ?? 'quintal',
      fetchedAt: ModelCodec.parseUtc(map['fetched_at']),
      expiresAt: ModelCodec.parseUtc(map['expires_at']),
      isDemoData: ModelCodec.intToBool(map['is_demo_data']),
    );
  }
}
