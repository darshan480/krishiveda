import 'package:uuid/uuid.dart';

/// Centralized UUID v4 generator and validator for offline-first entity IDs.
abstract final class UuidGenerator {
  static const Uuid _uuid = Uuid();

  /// Generates a globally unique RFC 4122 v4 identifier suitable for
  /// offline creation and future Supabase PostgreSQL synchronization.
  static String v4() => _uuid.v4();

  /// Returns true when [value] is a non-empty valid UUID string.
  static bool isValid(String value) => Uuid.isValidUUID(fromString: value);
}
