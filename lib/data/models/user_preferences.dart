import 'base_entity.dart';

/// Persisted user preferences mapped to the `user_preferences` table.
class UserPreferences extends SyncableEntity {
  UserPreferences({
    super.id,
    required this.userId,
    this.preferredLocale = 'en',
    this.themeMode = 'system',
    this.activeRoleId,
    this.notificationsEnabled = true,
    this.voiceAlertsEnabled = true,
    this.offlineModeOnly = false,
    String? ownerId,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  }) : super(ownerId: ownerId ?? userId);

  final String userId;
  final String preferredLocale;
  final String themeMode;
  final String? activeRoleId;
  final bool notificationsEnabled;
  final bool voiceAlertsEnabled;
  final bool offlineModeOnly;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(userId, 'userId');
    ModelCodec.requireNonEmpty(preferredLocale, 'preferredLocale');
    ModelCodec.requireNonEmpty(themeMode, 'themeMode');
  }

  UserPreferences copyWith({
    String? preferredLocale,
    String? themeMode,
    String? activeRoleId,
    bool? notificationsEnabled,
    bool? voiceAlertsEnabled,
    bool? offlineModeOnly,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return UserPreferences(
      id: id,
      userId: userId,
      preferredLocale: preferredLocale ?? this.preferredLocale,
      themeMode: themeMode ?? this.themeMode,
      activeRoleId: activeRoleId ?? this.activeRoleId,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      voiceAlertsEnabled: voiceAlertsEnabled ?? this.voiceAlertsEnabled,
      offlineModeOnly: offlineModeOnly ?? this.offlineModeOnly,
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
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'user_id': userId,
        'preferred_locale': preferredLocale.trim(),
        'theme_mode': themeMode.trim(),
        'active_role_id': activeRoleId?.trim(),
        'notifications_enabled': ModelCodec.boolToInt(notificationsEnabled),
        'voice_alerts_enabled': ModelCodec.boolToInt(voiceAlertsEnabled),
        'offline_mode_only': ModelCodec.boolToInt(offlineModeOnly),
      };

  factory UserPreferences.fromMap(Map<String, Object?> map) {
    return UserPreferences(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      preferredLocale: (map['preferred_locale'] as String?) ?? 'en',
      themeMode: (map['theme_mode'] as String?) ?? 'system',
      activeRoleId: map['active_role_id'] as String?,
      notificationsEnabled:
          ModelCodec.intToBool(map['notifications_enabled'], fallback: true),
      voiceAlertsEnabled:
          ModelCodec.intToBool(map['voice_alerts_enabled'], fallback: true),
      offlineModeOnly: ModelCodec.intToBool(map['offline_mode_only']),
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
