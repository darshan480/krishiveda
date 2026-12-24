import '../../../data/models/user_model.dart';
import '../../../data/models/user_preferences.dart';
import '../../../data/models/user_role.dart';

/// High-level lifecycle states for authentication and offline session access.
enum AuthStatus {
  initializing,
  unauthenticated,
  awaitingEmailVerification,
  authenticatedOnline,
  authenticatedOffline,
  sessionExpired,
  error,
}

/// Lightweight identity returned by the authentication provider.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.emailVerified,
    this.fullName,
    this.phone,
    this.primaryRole = UserRole.farmer,
  });

  final String id;
  final String email;
  final bool emailVerified;
  final String? fullName;
  final String? phone;
  final UserRole primaryRole;
}

/// Authenticated session metadata persisted securely for offline continuity.
///
/// Never contains plaintext passwords.
class AuthSession {
  const AuthSession({
    required this.user,
    required this.isOnlineVerified,
    required this.verifiedAtUtc,
    this.expiresAtUtc,
  });

  final AuthUser user;
  final bool isOnlineVerified;
  final DateTime verifiedAtUtc;
  final DateTime? expiresAtUtc;

  bool isExpiredAt(DateTime nowUtc) {
    final DateTime? expiry = expiresAtUtc;
    if (expiry == null) {
      return false;
    }
    return nowUtc.toUtc().isAfter(expiry.toUtc());
  }
}

/// Immutable authentication state exposed to navigation and UI layers.
class AuthState {
  const AuthState({
    required this.status,
    this.session,
    this.localUser,
    this.roles = const <UserRoleAssignment>[],
    this.preferences,
    this.pendingEmail,
    this.errorMessage,
    this.infoMessage,
    this.isLoading = false,
    this.isSupabaseConfigured = false,
  });

  const AuthState.initializing({bool isSupabaseConfigured = false})
      : this(
          status: AuthStatus.initializing,
          isSupabaseConfigured: isSupabaseConfigured,
        );

  final AuthStatus status;
  final AuthSession? session;
  final UserModel? localUser;
  final List<UserRoleAssignment> roles;
  final UserPreferences? preferences;
  final String? pendingEmail;
  final String? errorMessage;
  final String? infoMessage;
  final bool isLoading;
  final bool isSupabaseConfigured;

  bool get isAuthenticated =>
      status == AuthStatus.authenticatedOnline ||
      status == AuthStatus.authenticatedOffline;

  bool get isOfflineSession => status == AuthStatus.authenticatedOffline;

  bool get isOnlineAuthenticated => status == AuthStatus.authenticatedOnline;

  String? get activeUserId => session?.user.id ?? localUser?.id;

  AuthState copyWith({
    AuthStatus? status,
    AuthSession? session,
    bool clearSession = false,
    UserModel? localUser,
    bool clearLocalUser = false,
    List<UserRoleAssignment>? roles,
    UserPreferences? preferences,
    bool clearPreferences = false,
    String? pendingEmail,
    bool clearPendingEmail = false,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
    bool? isLoading,
    bool? isSupabaseConfigured,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      localUser: clearLocalUser ? null : (localUser ?? this.localUser),
      roles: roles ?? this.roles,
      preferences: clearPreferences ? null : (preferences ?? this.preferences),
      pendingEmail:
          clearPendingEmail ? null : (pendingEmail ?? this.pendingEmail),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      isLoading: isLoading ?? this.isLoading,
      isSupabaseConfigured: isSupabaseConfigured ?? this.isSupabaseConfigured,
    );
  }
}
