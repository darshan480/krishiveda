/// Typed error codes for authentication, session, and offline restrictions.
enum AuthErrorCode {
  notConfigured,
  offlineRestricted,
  invalidCredentials,
  emailNotVerified,
  emailAlreadyInUse,
  weakPassword,
  sessionExpired,
  accountConflict,
  networkError,
  unknown,
}

/// Domain exception thrown by authentication services and repositories.
class AppAuthException implements Exception {
  const AppAuthException(
    this.code,
    this.message, {
    this.cause,
  });

  final AuthErrorCode code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'AppAuthException(${code.name}): $message';
}
