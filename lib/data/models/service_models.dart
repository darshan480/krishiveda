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

/// Verified agricultural scheme reference with normalized official metadata.
class GovernmentScheme {
  GovernmentScheme({
    String? id,
    required this.schemeCode,
    required this.title,
    required this.summary,
    this.department,
    this.centralOrState = 'central',
    this.applicableStates,
    this.eligibilityCriteria,
    this.benefitSummary,
    this.requiredDocuments,
    this.applicationProcess,
    this.applicationStartDate,
    this.applicationDeadline,
    this.officialApplicationUrl,
    this.sourceUrl,
    this.publicationDate,
    this.lastVerifiedDate,
    this.stateScope = 'central',
    required DateTime fetchedAt,
  })  : id = id ?? UuidGenerator.v4(),
        fetchedAt = fetchedAt.toUtc();

  final String id;
  final String schemeCode;
  final String title;
  final String summary;
  final String? department;
  final String centralOrState;
  final String? applicableStates;
  final String? eligibilityCriteria;
  final String? benefitSummary;
  final String? requiredDocuments;
  final String? applicationProcess;
  final String? applicationStartDate;
  final String? applicationDeadline;
  final String? officialApplicationUrl;
  final String? sourceUrl;
  final String? publicationDate;
  final String? lastVerifiedDate;
  final String stateScope;
  final DateTime fetchedAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'scheme_code': schemeCode,
        'title': title,
        'department': department,
        'central_or_state': centralOrState,
        'applicable_states': applicableStates,
        'summary': summary,
        'eligibility_criteria': eligibilityCriteria,
        'benefit_summary': benefitSummary,
        'required_documents': requiredDocuments,
        'application_process': applicationProcess,
        'application_start_date': applicationStartDate,
        'application_deadline': applicationDeadline,
        'official_application_url': officialApplicationUrl,
        'source_url': sourceUrl,
        'publication_date': publicationDate,
        'last_verified_date': lastVerifiedDate,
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
      department: map['department'] as String?,
      centralOrState: (map['central_or_state'] as String?) ?? 'central',
      applicableStates: map['applicable_states'] as String?,
      eligibilityCriteria: map['eligibility_criteria'] as String?,
      benefitSummary: map['benefit_summary'] as String?,
      requiredDocuments: map['required_documents'] as String?,
      applicationProcess: map['application_process'] as String?,
      applicationStartDate: map['application_start_date'] as String?,
      applicationDeadline: map['application_deadline'] as String?,
      officialApplicationUrl: map['official_application_url'] as String?,
      sourceUrl: map['source_url'] as String?,
      publicationDate: map['publication_date'] as String?,
      lastVerifiedDate: map['last_verified_date'] as String?,
      stateScope: (map['state_scope'] as String?) ?? 'central',
      fetchedAt: ModelCodec.parseUtc(map['fetched_at']),
    );
  }
}

/// Cached mandi commodity price record with explicit staleness & provenance metadata.
class MandiPriceCache {
  MandiPriceCache({
    String? id,
    required this.commodity,
    this.variety,
    this.grade,
    required this.marketName,
    this.district,
    this.state,
    required this.minPricePaise,
    required this.maxPricePaise,
    required this.modalPricePaise,
    this.unitName = 'quintal',
    this.reportedDate,
    required DateTime fetchedAt,
    required DateTime expiresAt,
    this.isDemoData = false,
    this.sourceLabel = 'agmarknet_api',
  })  : id = id ??
            _deterministicKey(
              commodity: commodity,
              marketName: marketName,
              variety: variety,
              grade: grade,
              reportedDate: reportedDate,
              unitName: unitName,
            ),
        fetchedAt = fetchedAt.toUtc(),
        expiresAt = expiresAt.toUtc();

  static String _deterministicKey({
    required String commodity,
    required String marketName,
    String? variety,
    String? grade,
    String? reportedDate,
    required String unitName,
  }) {
    if (reportedDate == null || reportedDate.trim().isEmpty) {
      return UuidGenerator.v4();
    }
    String norm(String? s) =>
        (s ?? '').trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return 'agm_${norm(commodity)}_${norm(marketName)}_${norm(variety)}_${norm(grade)}_${norm(reportedDate)}_${norm(unitName)}';
  }

  final String id;
  final String commodity;
  final String? variety;
  final String? grade;
  final String marketName;
  final String? district;
  final String? state;
  final int minPricePaise;
  final int maxPricePaise;
  final int modalPricePaise;
  final String unitName;
  final String? reportedDate;
  final DateTime fetchedAt;
  final DateTime expiresAt;
  final bool isDemoData;
  final String sourceLabel;

  bool get isManualImport => sourceLabel == 'csv_import';

  bool isStaleAt(DateTime nowUtc) =>
      isManualImport || nowUtc.toUtc().isAfter(expiresAt);

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'commodity': commodity,
        'variety': variety,
        'grade': grade,
        'market_name': marketName,
        'district': district,
        'state': state,
        'min_price_paise': minPricePaise,
        'max_price_paise': maxPricePaise,
        'modal_price_paise': modalPricePaise,
        'unit_name': unitName,
        'reported_date': reportedDate,
        'fetched_at': ModelCodec.toUtcIso(fetchedAt),
        'expires_at': ModelCodec.toUtcIso(expiresAt),
        'is_demo_data': isDemoData ? 1 : 0,
        'source_label': sourceLabel,
        'created_at': ModelCodec.toUtcIso(fetchedAt),
        'updated_at': ModelCodec.toUtcIso(fetchedAt),
      };

  factory MandiPriceCache.fromMap(Map<String, Object?> map) {
    return MandiPriceCache(
      id: map['id']! as String,
      commodity: map['commodity']! as String,
      variety: map['variety'] as String?,
      grade: map['grade'] as String?,
      marketName: map['market_name']! as String,
      district: map['district'] as String?,
      state: map['state'] as String?,
      minPricePaise: map['min_price_paise']! as int,
      maxPricePaise: map['max_price_paise']! as int,
      modalPricePaise: map['modal_price_paise']! as int,
      unitName: (map['unit_name'] as String?) ?? 'quintal',
      reportedDate: map['reported_date'] as String?,
      fetchedAt: ModelCodec.parseUtc(map['fetched_at']),
      expiresAt: ModelCodec.parseUtc(map['expires_at']),
      isDemoData: ModelCodec.intToBool(map['is_demo_data']),
      sourceLabel: (map['source_label'] as String?) ?? 'agmarknet_api',
    );
  }
}

/// Farmer-configured mandi price watch/alert rule.
class MandiPriceAlert {
  MandiPriceAlert({
    String? id,
    required this.ownerId,
    required this.commodity,
    this.marketName,
    this.targetPricePaise,
    this.changeThresholdPct,
    this.isActive = true,
    this.lastTriggeredAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? UuidGenerator.v4(),
        createdAt = (createdAt ?? DateTime.now()).toUtc(),
        updatedAt = (updatedAt ?? DateTime.now()).toUtc();

  final String id;
  final String ownerId;
  final String commodity;
  final String? marketName;
  final int? targetPricePaise;
  final double? changeThresholdPct;
  final bool isActive;
  final DateTime? lastTriggeredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'owner_id': ownerId,
        'commodity': commodity.trim(),
        'market_name': marketName?.trim(),
        'target_price_paise': targetPricePaise,
        'change_threshold_pct': changeThresholdPct,
        'is_active': isActive ? 1 : 0,
        'last_triggered_at': ModelCodec.toNullableUtcIso(lastTriggeredAt),
        'created_at': ModelCodec.toUtcIso(createdAt),
        'updated_at': ModelCodec.toUtcIso(updatedAt),
      };

  factory MandiPriceAlert.fromMap(Map<String, Object?> map) {
    return MandiPriceAlert(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      commodity: map['commodity']! as String,
      marketName: map['market_name'] as String?,
      targetPricePaise: map['target_price_paise'] as int?,
      changeThresholdPct: (map['change_threshold_pct'] as num?)?.toDouble(),
      isActive: ModelCodec.intToBool(map['is_active']),
      lastTriggeredAt: ModelCodec.parseNullableUtc(map['last_triggered_at']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Cached YouTube Data API v3 educational video metadata (never downloads media).
class YoutubeVideoItem {
  YoutubeVideoItem({
    String? id,
    required this.videoId,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.channelName,
    required this.publishedAt,
    required this.videoUrl,
    this.duration,
    this.languageCode = 'en',
    required this.queryTag,
    this.isCredibleInstitution = false,
    required DateTime fetchedAt,
    required DateTime expiresAt,
  })  : id = id ?? UuidGenerator.v4(),
        fetchedAt = fetchedAt.toUtc(),
        expiresAt = expiresAt.toUtc();

  final String id;
  final String videoId;
  final String title;
  final String description;
  final String thumbnailUrl;
  final String channelName;
  final String publishedAt;
  final String videoUrl;
  final String? duration;
  final String languageCode;
  final String queryTag;
  final bool isCredibleInstitution;
  final DateTime fetchedAt;
  final DateTime expiresAt;

  bool isStaleAt(DateTime nowUtc) => nowUtc.toUtc().isAfter(expiresAt);

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'video_id': videoId,
        'title': title,
        'description': description,
        'thumbnail_url': thumbnailUrl,
        'channel_name': channelName,
        'published_at': publishedAt,
        'video_url': videoUrl,
        'duration': duration,
        'language_code': languageCode,
        'query_tag': queryTag,
        'is_credible_institution': isCredibleInstitution ? 1 : 0,
        'fetched_at': ModelCodec.toUtcIso(fetchedAt),
        'expires_at': ModelCodec.toUtcIso(expiresAt),
        'created_at': ModelCodec.toUtcIso(fetchedAt),
        'updated_at': ModelCodec.toUtcIso(fetchedAt),
      };

  factory YoutubeVideoItem.fromMap(Map<String, Object?> map) {
    return YoutubeVideoItem(
      id: map['id']! as String,
      videoId: map['video_id']! as String,
      title: map['title']! as String,
      description: map['description']! as String,
      thumbnailUrl: map['thumbnail_url']! as String,
      channelName: map['channel_name']! as String,
      publishedAt: map['published_at']! as String,
      videoUrl: map['video_url']! as String,
      duration: map['duration'] as String?,
      languageCode: (map['language_code'] as String?) ?? 'en',
      queryTag: map['query_tag']! as String,
      isCredibleInstitution: ModelCodec.intToBool(map['is_credible_institution']),
      fetchedAt: ModelCodec.parseUtc(map['fetched_at']),
      expiresAt: ModelCodec.parseUtc(map['expires_at']),
    );
  }
}
