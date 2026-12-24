import 'package:flutter/foundation.dart';

import '../../../core/errors/auth_exceptions.dart';
import '../../../data/models/user_role.dart';
import '../data/auth_repository.dart';
import '../domain/auth_state.dart';

/// State controller bridging [AuthRepository] with Flutter UI and route guards.
class AuthController extends ChangeNotifier {
  AuthController({required this.repository})
      : _state = AuthState.initializing(
          isSupabaseConfigured: repository.isSupabaseConfigured,
        );

  final AuthRepository repository;

  AuthState _state;
  AuthState get state => _state;

  bool get isSupabaseConfigured => repository.isSupabaseConfigured;

  /// Restores any valid online or offline-verified session.
  Future<void> initialize() async {
    _emit(
      _state.copyWith(
        status: AuthStatus.initializing,
        isLoading: true,
        clearError: true,
        clearInfo: true,
        isSupabaseConfigured: repository.isSupabaseConfigured,
      ),
    );

    try {
      final AuthState restored = await repository.restoreSession();
      _emit(restored.copyWith(isLoading: false));
    } on AppAuthException catch (error) {
      _emit(
        AuthState(
          status: AuthStatus.error,
          errorMessage: error.message,
          isSupabaseConfigured: repository.isSupabaseConfigured,
        ),
      );
    } catch (_) {
      _emit(
        AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: 'Could not restore session. Please sign in again.',
          isSupabaseConfigured: repository.isSupabaseConfigured,
        ),
      );
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy();
    try {
      final AuthState next = await repository.signIn(
        email: email,
        password: password,
      );
      _emit(next.copyWith(isLoading: false));
      return next.isAuthenticated;
    } on AppAuthException catch (error) {
      _emit(
        _state.copyWith(
          status: error.code == AuthErrorCode.emailNotVerified
              ? AuthStatus.awaitingEmailVerification
              : AuthStatus.unauthenticated,
          pendingEmail: error.code == AuthErrorCode.emailNotVerified
              ? email.trim()
              : _state.pendingEmail,
          errorMessage: error.message,
          isLoading: false,
        ),
      );
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole primaryRole,
    String? phone,
  }) async {
    _setBusy();
    try {
      final AuthState next = await repository.register(
        fullName: fullName,
        email: email,
        password: password,
        primaryRole: primaryRole,
        phone: phone,
      );
      _emit(next.copyWith(isLoading: false));
      return next.isAuthenticated ||
          next.status == AuthStatus.awaitingEmailVerification;
    } on AppAuthException catch (error) {
      _emit(
        _state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage: error.message,
          isLoading: false,
        ),
      );
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _setBusy();
    try {
      await repository.sendPasswordReset(email);
      _emit(
        _state.copyWith(
          isLoading: false,
          clearError: true,
          infoMessage:
              'If an account exists for that email, a reset link has been sent.',
        ),
      );
      return true;
    } on AppAuthException catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.message));
      return false;
    }
  }

  Future<bool> resendVerification(String email) async {
    _setBusy();
    try {
      await repository.resendVerification(email);
      _emit(
        _state.copyWith(
          isLoading: false,
          clearError: true,
          infoMessage: 'Verification email resent. Please check your inbox.',
        ),
      );
      return true;
    } on AppAuthException catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.message));
      return false;
    }
  }

  Future<void> signOut() async {
    _setBusy();
    final AuthState next = await repository.signOut();
    _emit(next.copyWith(isLoading: false));
  }

  void clearMessages() {
    if (_state.errorMessage != null || _state.infoMessage != null) {
      _emit(_state.copyWith(clearError: true, clearInfo: true));
    }
  }

  void _setBusy() {
    _emit(_state.copyWith(isLoading: true, clearError: true, clearInfo: true));
  }

  void _emit(AuthState next) {
    _state = next;
    notifyListeners();
  }
}
