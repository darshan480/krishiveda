import '../../../data/models/user_role.dart';
import 'auth_state.dart';

/// Result returned from online registration.
class SignUpResult {
  const SignUpResult({
    required this.user,
    required this.requiresEmailVerification,
    this.session,
  });

  final AuthUser user;
  final bool requiresEmailVerification;
  final AuthSession? session;
}

/// Abstract contract for authentication providers (Supabase Auth in production,
/// mocks in unit/widget tests).
abstract interface class AuthService {
  /// Whether the remote authentication backend is configured for this build.
  bool get isConfigured;

  /// Registers a new account using email and password (no paid SMS OTP).
  Future<SignUpResult> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
    required UserRole primaryRole,
    String? phone,
  });

  /// Authenticates an existing account using email and password.
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  });

  /// Signs out the current remote session.
  Future<void> signOut();

  /// Sends a password reset email via the authentication provider.
  Future<void> sendPasswordResetEmail(String email);

  /// Updates the password for an online-authenticated user.
  Future<void> updatePassword(String newPassword);

  /// Resends the email verification link for a pending registration.
  Future<void> resendVerificationEmail(String email);

  /// Attempts to refresh and return the active remote session, if any.
  Future<AuthSession?> refreshSession();

  /// Returns the currently known remote session without forcing a refresh.
  AuthSession? get currentSession;

  /// Emits remote session changes (sign-in, refresh, sign-out).
  Stream<AuthSession?> get onSessionChanged;
}
