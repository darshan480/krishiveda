import '../../core/errors/database_exceptions.dart';
import 'base_entity.dart';
import 'user_role.dart';

/// Core user profile entity. Never stores passwords or authentication secrets.
class UserModel extends SyncableEntity {
  UserModel({
    super.id,
    String? ownerId,
    required this.fullName,
    this.phone,
    this.email,
    this.photoPath,
    this.state,
    this.district,
    this.villageOrCity,
    this.preferredLanguage = 'en',
    this.primaryRole = UserRole.farmer,
    this.profileCompleted = false,
    this.roleOnboardingCompleted = false,
    this.isActive = true,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? '');

  final String fullName;
  final String? phone;
  final String? email;
  final String? photoPath;
  final String? state;
  final String? district;
  final String? villageOrCity;
  final String preferredLanguage;
  final UserRole primaryRole;
  final bool profileCompleted;
  final bool roleOnboardingCompleted;
  final bool isActive;

  @override
  String get ownerId => super.ownerId.isEmpty ? id : super.ownerId;

  @override
  void validate() {
    ModelCodec.requireUuid(id, 'id');
    ModelCodec.requireNonEmpty(fullName, 'fullName');
    ModelCodec.requireNonEmpty(preferredLanguage, 'preferredLanguage');
    if (email != null && email!.trim().isNotEmpty && !email!.contains('@')) {
      throw const ValidationException('Invalid email format.', field: 'email');
    }
  }

  UserModel copyWith({
    String? id,
    String? ownerId,
    String? fullName,
    String? phone,
    String? email,
    String? photoPath,
    bool clearPhotoPath = false,
    String? state,
    String? district,
    String? villageOrCity,
    String? preferredLanguage,
    UserRole? primaryRole,
    bool? profileCompleted,
    bool? roleOnboardingCompleted,
    bool? isActive,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      state: state ?? this.state,
      district: district ?? this.district,
      villageOrCity: villageOrCity ?? this.villageOrCity,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      primaryRole: primaryRole ?? this.primaryRole,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      roleOnboardingCompleted:
          roleOnboardingCompleted ?? this.roleOnboardingCompleted,
      isActive: isActive ?? this.isActive,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      version: version ?? this.version,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toMap() {
    return <String, Object?>{
      ...syncColumnsToMap(),
      'owner_id': ownerId,
      'full_name': fullName.trim(),
      'phone': phone?.trim(),
      'email': email?.trim(),
      'photo_path': photoPath?.trim(),
      'state': state?.trim(),
      'district': district?.trim(),
      'village_or_city': villageOrCity?.trim(),
      'preferred_language': preferredLanguage.trim(),
      'primary_role': primaryRole.id,
      'profile_completed': ModelCodec.boolToInt(profileCompleted),
      'role_onboarding_completed':
          ModelCodec.boolToInt(roleOnboardingCompleted),
      'is_active': ModelCodec.boolToInt(isActive),
    };
  }

  factory UserModel.fromMap(Map<String, Object?> map) {
    final String roleId = (map['primary_role'] as String?) ?? UserRole.farmer.id;
    return UserModel(
      id: map['id']! as String,
      ownerId: (map['owner_id'] as String?) ?? (map['id']! as String),
      fullName: map['full_name']! as String,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      photoPath: map['photo_path'] as String?,
      state: map['state'] as String?,
      district: map['district'] as String?,
      villageOrCity: map['village_or_city'] as String?,
      preferredLanguage: (map['preferred_language'] as String?) ?? 'en',
      primaryRole: UserRole.fromId(roleId),
      profileCompleted: ModelCodec.intToBool(map['profile_completed']),
      roleOnboardingCompleted:
          ModelCodec.intToBool(map['role_onboarding_completed']),
      isActive: ModelCodec.intToBool(map['is_active'], fallback: true),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}

/// Multi-role assignment linking a [UserModel] to one or more [UserRole]s.
class UserRoleAssignment extends SyncableEntity {
  UserRoleAssignment({
    super.id,
    required this.userId,
    required this.role,
    this.badgeLabel,
    this.verificationStatus = RoleVerificationStatus.unverified,
    this.isPrimary = false,
    DateTime? assignedAt,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  })  : assignedAt = (assignedAt ?? DateTime.now()).toUtc(),
        super(ownerId: ownerId ?? userId);

  final String userId;
  final UserRole role;
  final String? badgeLabel;
  final RoleVerificationStatus verificationStatus;
  final bool isPrimary;
  final DateTime assignedAt;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
  }

  UserRoleAssignment copyWith({
    String? badgeLabel,
    RoleVerificationStatus? verificationStatus,
    bool? isPrimary,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return UserRoleAssignment(
      id: id,
      userId: userId,
      role: role,
      badgeLabel: badgeLabel ?? this.badgeLabel,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      isPrimary: isPrimary ?? this.isPrimary,
      assignedAt: assignedAt,
      ownerId: ownerId,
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
      'user_id': userId,
      'role_id': role.id,
      'badge_label': badgeLabel?.trim() ?? role.displayName,
      'verification_status': verificationStatus.id,
      'is_primary': ModelCodec.boolToInt(isPrimary),
      'assigned_at': ModelCodec.toUtcIso(assignedAt),
    };
  }

  factory UserRoleAssignment.fromMap(Map<String, Object?> map) {
    final String roleId = map['role_id']! as String;
    return UserRoleAssignment(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      role: UserRole.fromId(roleId),
      badgeLabel: map['badge_label'] as String?,
      verificationStatus: RoleVerificationStatus.fromString(
        map['verification_status'] as String?,
      ),
      isPrimary: ModelCodec.intToBool(map['is_primary']),
      assignedAt: ModelCodec.parseUtc(map['assigned_at']),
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

/// Farmer-specific profile extension linked 1:1 with [UserModel].
class FarmerProfile extends SyncableEntity {
  FarmerProfile({
    super.id,
    required this.userId,
    this.experienceYears,
    this.primaryCrops,
    this.approxLandArea,
    this.landAreaUnit = 'acre',
    this.primaryFarmingType,
    this.district,
    this.state,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? userId);

  final String userId;
  final int? experienceYears;
  final String? primaryCrops;
  final double? approxLandArea;
  final String landAreaUnit;
  final String? primaryFarmingType;
  final String? district;
  final String? state;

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
    if (approxLandArea != null && approxLandArea! < 0) {
      throw const ValidationException(
        'approxLandArea cannot be negative.',
        field: 'approxLandArea',
      );
    }
  }

  @override
  Map<String, Object?> toMap() {
    return <String, Object?>{
      ...syncColumnsToMap(),
      'user_id': userId,
      'experience_years': experienceYears,
      'primary_crops': primaryCrops?.trim(),
      'approx_land_area': approxLandArea,
      'land_area_unit': landAreaUnit.trim(),
      'primary_farming_type': primaryFarmingType?.trim(),
      'district': district?.trim(),
      'state': state?.trim(),
    };
  }

  factory FarmerProfile.fromMap(Map<String, Object?> map) {
    return FarmerProfile(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      experienceYears: map['experience_years'] as int?,
      primaryCrops: map['primary_crops'] as String?,
      approxLandArea: (map['approx_land_area'] as num?)?.toDouble(),
      landAreaUnit: (map['land_area_unit'] as String?) ?? 'acre',
      primaryFarmingType: map['primary_farming_type'] as String?,
      district: map['district'] as String?,
      state: map['state'] as String?,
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

/// Worker-specific profile linked 1:1 with [UserModel].
class WorkerProfile extends SyncableEntity {
  WorkerProfile({
    super.id,
    required this.userId,
    this.skillsSummary,
    this.experienceYears,
    this.dailyWagePaise,
    this.isAvailable = true,
    this.preferredLocation,
    this.serviceRadiusKm,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? userId);

  final String userId;
  final String? skillsSummary;
  final int? experienceYears;
  final int? dailyWagePaise;
  final bool isAvailable;
  final String? preferredLocation;
  final double? serviceRadiusKm;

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
    if (dailyWagePaise != null) {
      ModelCodec.requireNonNegativeInt(dailyWagePaise!, 'dailyWagePaise');
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'skills_summary': skillsSummary?.trim(),
        'experience_years': experienceYears,
        'daily_wage_paise': dailyWagePaise,
        'is_available': ModelCodec.boolToInt(isAvailable),
        'preferred_location': preferredLocation?.trim(),
        'service_radius_km': serviceRadiusKm,
      };

  factory WorkerProfile.fromMap(Map<String, Object?> map) {
    return WorkerProfile(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      skillsSummary: map['skills_summary'] as String?,
      experienceYears: map['experience_years'] as int?,
      dailyWagePaise: map['daily_wage_paise'] as int?,
      isAvailable: ModelCodec.intToBool(map['is_available'], fallback: true),
      preferredLocation: map['preferred_location'] as String?,
      serviceRadiusKm: (map['service_radius_km'] as num?)?.toDouble(),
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

/// Buyer-specific profile linked 1:1 with [UserModel].
class BuyerProfile extends SyncableEntity {
  BuyerProfile({
    super.id,
    required this.userId,
    this.businessName,
    this.buyerCategory,
    this.preferredCommodities,
    this.preferredLocation,
    this.approxPurchaseQty,
    this.acceptsAgriWaste = false,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? userId);

  final String userId;
  final String? businessName;
  final String? buyerCategory;
  final String? preferredCommodities;
  final String? preferredLocation;
  final String? approxPurchaseQty;
  final bool acceptsAgriWaste;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'business_name': businessName?.trim(),
        'buyer_category': buyerCategory?.trim(),
        'preferred_commodities': preferredCommodities?.trim(),
        'preferred_location': preferredLocation?.trim(),
        'approx_purchase_qty': approxPurchaseQty?.trim(),
        'accepts_agri_waste': ModelCodec.boolToInt(acceptsAgriWaste),
      };

  factory BuyerProfile.fromMap(Map<String, Object?> map) {
    return BuyerProfile(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      businessName: map['business_name'] as String?,
      buyerCategory: map['buyer_category'] as String?,
      preferredCommodities: map['preferred_commodities'] as String?,
      preferredLocation: map['preferred_location'] as String?,
      approxPurchaseQty: map['approx_purchase_qty'] as String?,
      acceptsAgriWaste: ModelCodec.intToBool(map['accepts_agri_waste']),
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
