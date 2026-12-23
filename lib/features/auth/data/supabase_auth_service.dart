import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/auth_exceptions.dart';
import '../../../data/models/user_role.dart';
import '../domain/auth_service.dart';
import '../domain/auth_state.dart';

/// Production [AuthService] backed by Supabase Auth (free tier).
///
/// If [SupabaseConfig.isConfigured] is false or [Supabase] is not initialized,
/// every network operation fails honestly with [AuthErrorCode.notConfigured]
/// instead of faking authentication.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService({
    required this.config,
    this._clientOverride,
  });

  final SupabaseConfig config;
  final sb.SupabaseClient? _clientOverride;

  sb.SupabaseClient? get _client {
    if (_clientOverride != null) {
      return _clientOverride;
    }
    if (!config.isConfigured) {
      return null;
    }
    try {
      return sb.Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  bool get isConfigured => _client != null;

  sb.SupabaseClient _requireClient() {
    final sb.SupabaseClient? client = _client;
    if (client == null) {
      throw AppAuthException(
        AuthErrorCode.notConfigured,
        config.missingConfigMessage,
      );
    }
    return client;
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
    required UserRole primaryRole,
    String? phone,
  }) async {
    final sb.SupabaseClient client = _requireClient();
    try {
      final sb.AuthResponse response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, Object?>{
          'full_name': fullName.trim(),
          'primary_role': primaryRole.id,
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        },
      );
      final sb.User? user = response.user;
      if (user == null) {
        throw const AppAuthException(
          AuthErrorCode.unknown,
          'Registration did not return a user account. Please try again.',
        );
      }

      final AuthUser authUser = _mapUser(user);
      final sb.Session? session = response.session;
      return SignUpResult(
        user: authUser,
        requiresEmailVerification: session == null || !authUser.emailVerified,
        session: session == null ? null : _mapSession(session),
      );
    } on sb.AuthException catch (error) {
      throw _mapSupabaseError(error);
    } on AppAuthException {
      rethrow;
    } catch (error) {
      throw AppAuthException(
        AuthErrorCode.networkError,
        'Unable to reach authentication server. Check your internet connection.',
        cause: error,
      );
    }
  }

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final sb.SupabaseClient client = _requireClient();
    try {
      final sb.AuthResponse response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final sb.Session? session = response.session;
      if (session == null) {
        throw const AppAuthException(
          AuthErrorCode.invalidCredentials,
          'Unable to create a session. Please verify your email and credentials.',
        );
      }
      return _mapSession(session);
    } on sb.AuthException catch (error) {
      throw _mapSupabaseError(error);
    } on AppAuthException {
      rethrow;
    } catch (error) {
      throw AppAuthException(
        AuthErrorCode.networkError,
        'Unable to reach authentication server. Check your internet connection.',
        cause: error,
      );
    }
  }

  @override
  Future<void> signOut() async {
    final sb.SupabaseClient? client = _client;
    if (client == null) {
      return;
    }
    try {
      await client.auth.signOut();
    } on sb.AuthException catch (error) {
      throw _mapSupabaseError(error);
    } catch (error) {
      throw AppAuthException(
        AuthErrorCode.networkError,
        'Could not complete remote sign out. Local session will still be cleared.',
        cause: error,
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final sb.SupabaseClient client = _requireClient();
    try {
      await client.auth.resetPasswordForEmail(email.trim());
    } on sb.AuthException catch (error) {
      throw _mapSupabaseError(error);
    } catch (error) {
      throw AppAuthException(
        AuthErrorCode.networkError,
        'Unable to send password reset email while offline.',
        cause: error,
      );
    }
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    final sb.SupabaseClient client = _requireClient();
    try {
      await client.auth.updateUser(sb.UserAttributes(password: newPassword));
    } on sb.AuthException catch (error) {
      throw _mapSupabaseError(error);
    } catch (error) {
      throw AppAuthException(
        AuthErrorCode.networkError,
        'Password updates require an active internet connection.',
        cause: error,
      );
    }
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    final sb.SupabaseClient client = _requireClient();
    try {
      await client.auth.resend(
        type: sb.OtpType.signup,
        email: email.trim(),
      );
    } on sb.AuthException catch (error) {
      throw _mapSupabaseError(error);
    } catch (error) {
      throw AppAuthException(
        AuthErrorCode.networkError,
        'Unable to resend verification email. Check your internet connection.',
        cause: error,
      );
    }
  }

  @override
  Future<AuthSession?> refreshSession() async {
    final sb.SupabaseClient? client = _client;
    if (client == null) {
      return null;
    }
    final sb.Session? existing = client.auth.currentSession;
    if (existing == null) {
      return null;
    }
    try {
      final sb.AuthResponse refreshed = await client.auth.refreshSession();
      final sb.Session? session = refreshed.session;
      return session == null ? null : _mapSession(session);
    } on sb.AuthException catch (error) {
      throw _mapSupabaseError(error);
    } catch (error) {
      throw AppAuthException(
        AuthErrorCode.networkError,
        'Unable to refresh session online.',
        cause: error,
      );
    }
  }

  @override
  AuthSession? get currentSession {
    final sb.Session? session = _client?.auth.currentSession;
    return session == null ? null : _mapSession(session);
  }

  @override
  Stream<AuthSession?> get onSessionChanged {
    final sb.SupabaseClient? client = _client;
    if (client == null) {
      return const Stream<AuthSession?>.empty();
    }
    return client.auth.onAuthStateChange.map(
      (sb.AuthState event) =>
          event.session == null ? null : _mapSession(event.session!),
    );
  }

  AuthSession _mapSession(sb.Session session) {
    final int? expiresAtSec = session.expiresAt;
    return AuthSession(
      user: _mapUser(session.user),
      isOnlineVerified: true,
      verifiedAtUtc: DateTime.now().toUtc(),
      expiresAtUtc: expiresAtSec == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              expiresAtSec * 1000,
              isUtc: true,
            ),
    );
  }

  AuthUser _mapUser(sb.User user) {
    final Map<String, dynamic> meta = user.userMetadata ?? <String, dynamic>{};
    final String roleId =
        (meta['primary_role'] as String?) ?? UserRole.farmer.id;
    final UserRole role = UserRole.values.firstWhere(
      (UserRole r) => r.id == roleId,
      orElse: () => UserRole.farmer,
    );

    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      emailVerified: user.emailConfirmedAt != null,
      fullName: meta['full_name'] as String?,
      phone: meta['phone'] as String?,
      primaryRole: role,
    );
  }

  AppAuthException _mapSupabaseError(sb.AuthException error) {
    final String msg = error.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return AppAuthException(
        AuthErrorCode.invalidCredentials,
        'Incorrect email or password.',
        cause: error,
      );
    }
    if (msg.contains('email not confirmed')) {
      return AppAuthException(
        AuthErrorCode.emailNotVerified,
        'Please verify your email address before signing in.',
        cause: error,
      );
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return AppAuthException(
        AuthErrorCode.emailAlreadyInUse,
        'An account with this email already exists.',
        cause: error,
      );
    }
    if (msg.contains('password')) {
      return AppAuthException(
        AuthErrorCode.weakPassword,
        error.message,
        cause: error,
      );
    }
    if (msg.contains('expired') || msg.contains('refresh_token')) {
      return AppAuthException(
        AuthErrorCode.sessionExpired,
        'Your session has expired. Please sign in again.',
        cause: error,
      );
    }
    return AppAuthException(
      AuthErrorCode.unknown,
      error.message,
      cause: error,
    );
  }
}
