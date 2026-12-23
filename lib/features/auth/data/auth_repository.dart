import '../../../core/errors/auth_exceptions.dart';
import '../../../core/utils/uuid_generator.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/user_preferences.dart';
import '../../../data/models/user_role.dart';
import '../../../data/repositories/repository_contracts.dart';
import '../../../data/repositories/sqlite_user_preferences_repository.dart';
import '../domain/auth_service.dart';
import '../domain/auth_state.dart';
import 'secure_session_manager.dart';

/// Coordinates remote authentication ([AuthService]), secure offline session
/// persistence ([SessionManager]), and local SQLite identity records
/// ([UserRepository], [UserPreferencesRepository]).
class AuthRepository {
  AuthRepository({
    required this.authService,
    required this.sessionManager,
    required this.userRepository,
    required this.preferencesRepository,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  final AuthService authService;
  final SessionManager sessionManager;
  final UserRepository userRepository;
  final UserPreferencesRepository preferencesRepository;
  final DateTime Function() _clock;

  /// Offline grace window for previously online-verified sessions when remote
  /// refresh cannot be reached.
  static const Duration offlineGracePeriod = Duration(days: 14);

  bool get isSupabaseConfigured => authService.isConfigured;

  /// Restores an existing session on app launch.
  ///
  /// Prefers online refresh when configured. If offline/unreachable, allows
  /// access ONLY to a previously verified, non-expired secure session snapshot.
  Future<AuthState> restoreSession() async {
    final bool configured = authService.isConfigured;
    final AuthSession? cached = await sessionManager.readSession();

    if (configured) {
      try {
        final AuthSession? refreshed = await authService.refreshSession();
        if (refreshed != null) {
          if (!refreshed.user.emailVerified) {
            return AuthState(
              status: AuthStatus.awaitingEmailVerification,
              pendingEmail: refreshed.user.email,
              isSupabaseConfigured: configured,
            );
          }
          return await _syncAndBuildAuthenticatedState(
            refreshed,
            status: AuthStatus.authenticatedOnline,
          );
        }
      } on AppAuthException catch (error) {
        if (error.code == AuthErrorCode.sessionExpired) {
          await sessionManager.clearSession();
          return AuthState(
            status: AuthStatus.sessionExpired,
            errorMessage: error.message,
            isSupabaseConfigured: configured,
          );
        }
        // Network error falls through to offline session evaluation.
      }
    }

    if (cached != null) {
      final DateTime nowUtc = _clock();
      final bool graceExpired =
          nowUtc.difference(cached.verifiedAtUtc) > offlineGracePeriod;
      if (cached.isExpiredAt(nowUtc) || graceExpired) {
        await sessionManager.clearSession();
        return AuthState(
          status: AuthStatus.sessionExpired,
          errorMessage:
              'Your offline session expired. Please reconnect and sign in again.',
          isSupabaseConfigured: configured,
        );
      }

      if (!cached.user.emailVerified) {
        return AuthState(
          status: AuthStatus.awaitingEmailVerification,
          pendingEmail: cached.user.email,
          isSupabaseConfigured: configured,
        );
      }

      return _syncAndBuildAuthenticatedState(
        cached,
        status: AuthStatus.authenticatedOffline,
        saveToSecureStorage: false,
      );
    }

    return AuthState(
      status: AuthStatus.unauthenticated,
      isSupabaseConfigured: configured,
    );
  }

  /// Registers a new user online. Never allows offline registration bypass.
  Future<AuthState> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole primaryRole,
    String? phone,
  }) async {
    final SignUpResult result = await authService.signUpWithEmail(
      fullName: fullName,
      email: email,
      password: password,
      primaryRole: primaryRole,
      phone: phone,
    );

    if (result.requiresEmailVerification || result.session == null) {
      return AuthState(
        status: AuthStatus.awaitingEmailVerification,
        pendingEmail: result.user.email,
        infoMessage:
            'Account created. Please check your email and click the verification link.',
        isSupabaseConfigured: authService.isConfigured,
      );
    }

    return _syncAndBuildAuthenticatedState(
      result.session!,
      status: AuthStatus.authenticatedOnline,
    );
  }

  /// Signs in an existing user online and synchronizes their local identity.
  Future<AuthState> signIn({
    required String email,
    required String password,
  }) async {
    final AuthSession session = await authService.signInWithEmail(
      email: email,
      password: password,
    );

    if (!session.user.emailVerified) {
      return AuthState(
        status: AuthStatus.awaitingEmailVerification,
        pendingEmail: session.user.email,
        errorMessage: 'Please verify your email address before continuing.',
        isSupabaseConfigured: authService.isConfigured,
      );
    }

    // Ownership isolation: if a different user previously held the active
    // session on this device, clear the prior active session snapshot first
    // (preserving all owner-scoped SQLite records untouched).
    final String? previousUserId = await sessionManager.lastActiveUserId();
    if (previousUserId != null && previousUserId != session.user.id) {
      await sessionManager.clearSession();
    }

    return _syncAndBuildAuthenticatedState(
      session,
      status: AuthStatus.authenticatedOnline,
    );
  }

  Future<void> sendPasswordReset(String email) =>
      authService.sendPasswordResetEmail(email);

  Future<void> resendVerification(String email) =>
      authService.resendVerificationEmail(email);

  Future<void> updatePassword(String newPassword, {required AuthState state}) {
    if (!state.isOnlineAuthenticated) {
      throw const AppAuthException(
        AuthErrorCode.offlineRestricted,
        'Changing your password requires an active online session.',
      );
    }
    return authService.updatePassword(newPassword);
  }

  /// Clears remote and local session state while preserving owner-scoped SQLite
  /// farm records for future sign-in by the same user.
  Future<AuthState> signOut() async {
    try {
      await authService.signOut();
    } on AppAuthException {
      // Clear local session even if remote sign-out fails while offline.
    } finally {
      await sessionManager.clearSession();
    }
    return AuthState(
      status: AuthStatus.unauthenticated,
      isSupabaseConfigured: authService.isConfigured,
    );
  }

  Future<AuthState> _syncAndBuildAuthenticatedState(
    AuthSession session, {
    required AuthStatus status,
    bool saveToSecureStorage = true,
  }) async {
    final AuthUser authUser = session.user;
    if (!UuidGenerator.isValid(authUser.id)) {
      throw const AppAuthException(
        AuthErrorCode.unknown,
        'Authenticated user ID is not a valid UUID.',
      );
    }

    if (saveToSecureStorage) {
      await sessionManager.saveSession(session);
    }

    // Create or update local user record without duplicating or overwriting
    // existing profile details with blank values.
    UserModel? localUser = await userRepository.findById(authUser.id);
    if (localUser == null) {
      final UserModel created = UserModel(
        id: authUser.id,
        ownerId: authUser.id,
        fullName: (authUser.fullName != null &&
                authUser.fullName!.trim().isNotEmpty)
            ? authUser.fullName!.trim()
            : authUser.email.split('@').first,
        email: authUser.email,
        phone: authUser.phone,
        primaryRole: authUser.primaryRole,
      );
      localUser = await userRepository.createUser(
        created,
        initialRoles: <UserRole>[authUser.primaryRole],
      );
    } else if (localUser.email != authUser.email ||
        (authUser.phone != null &&
            authUser.phone!.isNotEmpty &&
            localUser.phone != authUser.phone)) {
      localUser = await userRepository.updateUser(
        localUser.copyWith(
          email: authUser.email,
          phone: authUser.phone ?? localUser.phone,
        ),
      );
    }

    final List<UserRoleAssignment> roles =
        await userRepository.getRolesForUser(authUser.id);
    UserPreferences? prefs =
        await preferencesRepository.getForUser(authUser.id);
    prefs ??= await preferencesRepository.savePreferences(
      UserPreferences(
        userId: authUser.id,
        preferredLocale: localUser.preferredLanguage,
      ),
    );

    return AuthState(
      status: status,
      session: session,
      localUser: localUser,
      roles: roles,
      preferences: prefs,
      isSupabaseConfigured: authService.isConfigured,
    );
  }
}
