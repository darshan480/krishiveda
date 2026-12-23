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
    this.preferredLanguage = 'en',
    this.primaryRole = UserRole.farmer,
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
  final String preferredLanguage;
  final UserRole primaryRole;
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
    String? preferredLanguage,
    UserRole? primaryRole,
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
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      primaryRole: primaryRole ?? this.primaryRole,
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
      'preferred_language': preferredLanguage.trim(),
      'primary_role': primaryRole.id,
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
      preferredLanguage: (map['preferred_language'] as String?) ?? 'en',
      primaryRole: UserRole.values.firstWhere(
        (UserRole r) => r.id == roleId,
        orElse: () => UserRole.farmer,
      ),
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
  final bool isPrimary;
  final DateTime assignedAt;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
  }

  UserRoleAssignment copyWith({
    String? badgeLabel,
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
      'is_primary': ModelCodec.boolToInt(isPrimary),
      'assigned_at': ModelCodec.toUtcIso(assignedAt),
    };
  }

  factory UserRoleAssignment.fromMap(Map<String, Object?> map) {
    final String roleId = map['role_id']! as String;
    return UserRoleAssignment(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      role: UserRole.values.firstWhere(
        (UserRole r) => r.id == roleId,
        orElse: () => UserRole.farmer,
      ),
      badgeLabel: map['badge_label'] as String?,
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
  }

  @override
  Map<String, Object?> toMap() {
    return <String, Object?>{
      ...syncColumnsToMap(),
      'user_id': userId,
      'experience_years': experienceYears,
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

/// Worker-specific profile contract (Phase 3+ full workflow).
class WorkerProfile extends SyncableEntity {
  WorkerProfile({
    super.id,
    required this.userId,
    this.skillsSummary,
    this.dailyWagePaise,
    this.isAvailable = true,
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
  final int? dailyWagePaise;
  final bool isAvailable;
  final double? serviceRadiusKm;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
    if (dailyWagePaise != null) {
      ModelCodec.requireNonNegativeInt(dailyWagePaise!, 'dailyWagePaise');
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'skills_summary': skillsSummary?.trim(),
        'daily_wage_paise': dailyWagePaise,
        'is_available': ModelCodec.boolToInt(isAvailable),
        'service_radius_km': serviceRadiusKm,
      };
}

/// Buyer-specific profile contract (Phase 4+ marketplace workflow).
class BuyerProfile extends SyncableEntity {
  BuyerProfile({
    super.id,
    required this.userId,
    this.businessName,
    this.buyerCategory,
    this.preferredCommodities,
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
        'accepts_agri_waste': ModelCodec.boolToInt(acceptsAgriWaste),
      };
}
