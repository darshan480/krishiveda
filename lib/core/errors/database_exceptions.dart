/// Base exception for local database initialization, migration, and query
/// failures in KRISHIVEDA.
class AppDatabaseException implements Exception {
  const AppDatabaseException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() =>
      cause == null ? 'AppDatabaseException: $message' : 'AppDatabaseException: $message ($cause)';
}

/// Exception thrown when domain or persistence validation fails before writing
/// to SQLite.
class ValidationException implements Exception {
  const ValidationException(this.message, {this.field});

  final String message;
  final String? field;

  @override
  String toString() => field == null
      ? 'ValidationException: $message'
      : 'ValidationException [$field]: $message';
}
