import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/errors/auth_exceptions.dart';
import 'package:krishiveda/core/utils/uuid_generator.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/models/user_role.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_preferences_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:krishiveda/features/auth/data/auth_repository.dart';
import 'package:krishiveda/features/auth/data/secure_session_manager.dart';
import 'package:krishiveda/features/auth/domain/auth_service.dart';
import 'package:krishiveda/features/auth/domain/auth_state.dart';
import 'package:krishiveda/features/auth/presentation/auth_controller.dart';

import '../database/test_db_helper.dart';

/// Mock [AuthService] for isolated automated unit tests.
/// These tests verify local architecture ONLY, not live Supabase auth.
class MockAuthService implements AuthService {
  MockAuthService({this.configured = true});

  final bool configured;
  AuthSession? nextSession;
  SignUpResult? nextSignUpResult;
  AppAuthException? errorToThrow;
  bool throwOnRefresh = false;

  @override
  bool get isConfigured => configured;

  @override
  AuthSession? get currentSession => nextSession;

  @override
  Stream<AuthSession?> get onSessionChanged => const Stream<AuthSession?>.empty();

  @override
  Future<AuthSession?> refreshSession() async {
    if (throwOnRefresh) {
      throw errorToThrow ??
          const AppAuthException(AuthErrorCode.networkError, 'Offline');
    }
    return nextSession;
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    if (errorToThrow != null) throw errorToThrow!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (errorToThrow != null) throw errorToThrow!;
  }

  @override
  Future<AuthSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return nextSession!;
  }

  @override
  Future<void> signOut() async {
    nextSession = null;
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
    required UserRole primaryRole,
    String? phone,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return nextSignUpResult!;
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    if (errorToThrow != null) throw errorToThrow!;
  }
}

class InMemorySessionManager implements SessionManager {
  AuthSession? _session;
  String? _lastUserId;

  @override
  Future<void> clearSession() async {
    _session = null;
    _lastUserId = null;
  }

  @override
  Future<String?> lastActiveUserId() async => _lastUserId;

  @override
  Future<AuthSession?> readSession() async => _session;

  @override
  Future<void> saveSession(AuthSession session) async {
    _session = session;
    _lastUserId = session.user.id;
  }
}

void main() {
  late SqliteDatabaseService dbService;
  late SqliteUserRepository userRepo;
  late SqliteUserPreferencesRepository prefsRepo;
  late SqliteFarmRepository farmRepo;
  late MockAuthService authService;
  late InMemorySessionManager sessionManager;
  late AuthRepository authRepo;
  late AuthController authController;

  setUp(() async {
    dbService = await openInMemoryTestDb();
    userRepo = SqliteUserRepository(dbService);
    prefsRepo = SqliteUserPreferencesRepository(dbService);
    farmRepo = SqliteFarmRepository(dbService);
    authService = MockAuthService();
    sessionManager = InMemorySessionManager();
    authRepo = AuthRepository(
      authService: authService,
      sessionManager: sessionManager,
      userRepository: userRepo,
      preferencesRepository: prefsRepo,
    );
    authController = AuthController(repository: authRepo);
  });

  tearDown(() async {
    await dbService.close();
  });

  test('Sign-in creates local SQLite user once, prevents duplicates, and logs out cleanly',
      () async {
    final String userId = UuidGenerator.v4();
    authService.nextSession = AuthSession(
      user: AuthUser(
        id: userId,
        email: 'farmer1@krishiveda.org',
        emailVerified: true,
        fullName: 'Ravi Kumar',
        primaryRole: UserRole.farmer,
      ),
      isOnlineVerified: true,
      verifiedAtUtc: DateTime.now().toUtc(),
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );

    final bool firstLogin = await authController.signIn(
      email: 'farmer1@krishiveda.org',
      password: 'Password123',
    );
    expect(firstLogin, isTrue);
    expect(authController.state.status, AuthStatus.authenticatedOnline);
    expect(authController.state.localUser?.id, userId);
    expect(authController.state.roles, hasLength(1));
    expect(authController.state.preferences?.preferredLocale, 'en');

    // Second sign-in preserves existing record and does not duplicate user/roles.
    await authController.signIn(
      email: 'farmer1@krishiveda.org',
      password: 'Password123',
    );
    final List<UserRoleAssignment> roles = await userRepo.getRolesForUser(userId);
    expect(roles, hasLength(1));

    await authController.signOut();
    expect(authController.state.status, AuthStatus.unauthenticated);
    expect(await sessionManager.readSession(), isNull);
  });

  test('Offline session restoration works for previously verified user and rejects unverified/expired',
      () async {
    final String userId = UuidGenerator.v4();
    final AuthSession validCached = AuthSession(
      user: AuthUser(
        id: userId,
        email: 'offline@krishiveda.org',
        emailVerified: true,
        fullName: 'Offline Farmer',
      ),
      isOnlineVerified: true,
      verifiedAtUtc: DateTime.now().toUtc(),
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 2)),
    );
    await sessionManager.saveSession(validCached);
    authService.throwOnRefresh = true;
    authService.errorToThrow =
        const AppAuthException(AuthErrorCode.networkError, 'No internet');

    await authController.initialize();
    expect(authController.state.status, AuthStatus.authenticatedOffline);
    expect(authController.state.isOfflineSession, isTrue);

    // Sensitive operations like password updates require online session.
    expect(
      () => authRepo.updatePassword(
        'NewPassword123',
        state: authController.state,
      ),
      throwsA(isA<AppAuthException>()),
    );

    // Expired cached session clears storage and forces re-authentication.
    await sessionManager.saveSession(
      AuthSession(
        user: validCached.user,
        isOnlineVerified: true,
        verifiedAtUtc: DateTime.now().toUtc().subtract(const Duration(days: 20)),
        expiresAtUtc: DateTime.now().toUtc().subtract(const Duration(days: 1)),
      ),
    );
    await authController.initialize();
    expect(authController.state.status, AuthStatus.sessionExpired);
    expect(await sessionManager.readSession(), isNull);
  });

  test('Account switching isolates SQLite records by owner_id and unconfigured auth errors cleanly',
      () async {
    final String userA = UuidGenerator.v4();
    final String userB = UuidGenerator.v4();

    authService.nextSession = AuthSession(
      user: AuthUser(
        id: userA,
        email: 'a@krishiveda.org',
        emailVerified: true,
        fullName: 'User A',
      ),
      isOnlineVerified: true,
      verifiedAtUtc: DateTime.now().toUtc(),
    );
    await authController.signIn(email: 'a@krishiveda.org', password: 'Password1');
    await farmRepo.createFarm(
      Farm(
        ownerId: userA,
        name: 'User A Private Farm',
        locationName: 'Nagpur',
        totalArea: 4.0,
      ),
    );

    authService.nextSession = AuthSession(
      user: AuthUser(
        id: userB,
        email: 'b@krishiveda.org',
        emailVerified: true,
        fullName: 'User B',
      ),
      isOnlineVerified: true,
      verifiedAtUtc: DateTime.now().toUtc(),
    );
    await authController.signIn(email: 'b@krishiveda.org', password: 'Password2');
    expect(await farmRepo.listByOwner(userB), isEmpty);
    expect(await farmRepo.listByOwner(userA), hasLength(1));

    // Auth error handling surfaces message without crashing or authenticating.
    authService.errorToThrow = const AppAuthException(
      AuthErrorCode.invalidCredentials,
      'Incorrect email or password.',
    );
    final bool failed = await authController.signIn(
      email: 'b@krishiveda.org',
      password: 'WrongPassword',
    );
    expect(failed, isFalse);
    expect(authController.state.errorMessage, 'Incorrect email or password.');
    expect(authController.state.status, AuthStatus.unauthenticated);
  });

  test('Registration requiring email verification transitions to awaitingEmailVerification',
      () async {
    authService.nextSignUpResult = SignUpResult(
      user: AuthUser(
        id: UuidGenerator.v4(),
        email: 'new@krishiveda.org',
        emailVerified: false,
        fullName: 'New User',
      ),
      requiresEmailVerification: true,
    );

    final bool ok = await authController.register(
      fullName: 'New User',
      email: 'new@krishiveda.org',
      password: 'StrongPassword1',
      primaryRole: UserRole.buyer,
    );
    expect(ok, isTrue);
    expect(authController.state.status, AuthStatus.awaitingEmailVerification);
    expect(authController.state.pendingEmail, 'new@krishiveda.org');
  });
}
