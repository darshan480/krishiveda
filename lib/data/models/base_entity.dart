import '../../core/errors/database_exceptions.dart';
import '../../core/utils/uuid_generator.dart';

/// Synchronization lifecycle state for offline-first records.
enum SyncStatus {
  pending('pending'),
  synced('synced'),
  failed('failed'),
  conflict('conflict');

  const SyncStatus(this.value);

  final String value;

  static SyncStatus fromString(String? raw) {
    return SyncStatus.values.firstWhere(
      (SyncStatus s) => s.value == raw,
      orElse: () => SyncStatus.pending,
    );
  }
}

/// Shared validation and UTC serialization helpers across all data models.
abstract final class ModelCodec {
  static String requireNonEmpty(String value, String field) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ValidationException('$field cannot be empty.', field: field);
    }
    return trimmed;
  }

  static String requireUuid(String value, String field) {
    final String trimmed = requireNonEmpty(value, field);
    if (!UuidGenerator.isValid(trimmed)) {
      throw ValidationException(
        '$field must be a valid UUID string.',
        field: field,
      );
    }
    return trimmed;
  }

  static double requirePositive(double value, String field) {
    if (value.isNaN || value.isInfinite || value <= 0) {
      throw ValidationException(
        '$field must be greater than zero.',
        field: field,
      );
    }
    return value;
  }

  static int requireNonNegativeInt(int value, String field) {
    if (value < 0) {
      throw ValidationException(
        '$field cannot be negative.',
        field: field,
      );
    }
    return value;
  }

  static double? validateOptionalPh(double? ph, String field) {
    if (ph == null) {
      return null;
    }
    if (ph.isNaN || ph < 0 || ph > 14) {
      throw ValidationException(
        '$field must be between 0.0 and 14.0.',
        field: field,
      );
    }
    return ph;
  }

  static String toUtcIso(DateTime dt) => dt.toUtc().toIso8601String();

  static String? toNullableUtcIso(DateTime? dt) =>
      dt?.toUtc().toIso8601String();

  static DateTime parseUtc(Object? raw, {DateTime? fallback}) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.parse(raw).toUtc();
    }
    if (fallback != null) {
      return fallback.toUtc();
    }
    throw const ValidationException('Expected UTC ISO-8601 timestamp.');
  }

  static DateTime? parseNullableUtc(Object? raw) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.parse(raw).toUtc();
    }
    return null;
  }

  static bool intToBool(Object? raw, {bool fallback = false}) {
    if (raw is int) {
      return raw != 0;
    }
    if (raw is bool) {
      return raw;
    }
    return fallback;
  }

  static int boolToInt(bool value) => value ? 1 : 0;
}

/// Common base metadata shared by all synchronizable KRISHIVEDA entities.
abstract class SyncableEntity {
  SyncableEntity({
    String? id,
    required this.ownerId,
    this.syncStatus = SyncStatus.pending,
    DateTime? lastSyncedAt,
    this.version = 1,
    this.isDeleted = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? UuidGenerator.v4(),
        lastSyncedAt = lastSyncedAt?.toUtc(),
        createdAt = (createdAt ?? DateTime.now()).toUtc(),
        updatedAt = (updatedAt ?? DateTime.now()).toUtc();

  final String id;
  final String ownerId;
  final SyncStatus syncStatus;
  final DateTime? lastSyncedAt;
  final int version;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Validates common identity, ownership, and version invariants.
  void validateCommon() {
    ModelCodec.requireUuid(id, 'id');
    ModelCodec.requireNonEmpty(ownerId, 'ownerId');
    if (version < 1) {
      throw const ValidationException('version must be >= 1.', field: 'version');
    }
  }

  /// Validates domain-specific fields before persistence.
  void validate();

  /// Serializes entity fields into a SQLite / Supabase compatible map.
  Map<String, Object?> toMap();

  /// Serializes shared sync and audit columns.
  Map<String, Object?> syncColumnsToMap() {
    return <String, Object?>{
      'id': id,
      'owner_id': ownerId,
      'sync_status': syncStatus.value,
      'last_synced_at': ModelCodec.toNullableUtcIso(lastSyncedAt),
      'version': version,
      'is_deleted': ModelCodec.boolToInt(isDeleted),
      'created_at': ModelCodec.toUtcIso(createdAt),
      'updated_at': ModelCodec.toUtcIso(updatedAt),
    };
  }
}
