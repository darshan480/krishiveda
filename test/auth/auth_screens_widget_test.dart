import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/app/krishiveda_app.dart';
import 'package:krishiveda/core/localization/auth_strings.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/models/user_preferences.dart';
import 'package:krishiveda/data/models/user_role.dart';
import 'package:krishiveda/data/repositories/repository_contracts.dart';
import 'package:krishiveda/data/repositories/sqlite_user_preferences_repository.dart';
import 'package:krishiveda/features/auth/data/auth_repository.dart';
import 'package:krishiveda/features/auth/presentation/auth_controller.dart';

import 'auth_repository_and_controller_test.dart';

class _InMemoryUserRepository implements UserRepository {
  final Map<String, UserModel> _users = <String, UserModel>{};
  final Map<String, List<UserRoleAssignment>> _roles =
      <String, List<UserRoleAssignment>>{};
  final Map<String, FarmerProfile> _profiles = <String, FarmerProfile>{};

  @override
  Future<UserRoleAssignment> assignRole(
    String userId,
    UserRole role, {
    bool isPrimary = false,
    String? badgeLabel,
  }) async {
    final UserRoleAssignment a = UserRoleAssignment(
      userId: userId,
      role: role,
      isPrimary: isPrimary,
      badgeLabel: badgeLabel,
    );
    _roles.putIfAbsent(userId, () => <UserRoleAssignment>[]).add(a);
    return a;
  }

  @override
  Future<UserModel> createUser(
    UserModel user, {
    List<UserRole>? initialRoles,
  }) async {
    _users[user.id] = user;
    for (final UserRole r in initialRoles ?? <UserRole>[user.primaryRole]) {
      await assignRole(user.id, r, isPrimary: r == user.primaryRole);
    }
    return user;
  }

  @override
  Future<void> deleteUser(String userId) async => _users.remove(userId);

  @override
  Future<UserModel?> findById(String userId) async => _users[userId];

  @override
  Future<FarmerProfile?> getFarmerProfile(String userId) async =>
      _profiles[userId];

  @override
  Future<List<UserRoleAssignment>> getRolesForUser(String userId) async =>
      _roles[userId] ?? const <UserRoleAssignment>[];

  @override
  Future<void> removeRole(String userId, UserRole role) async {
    _roles[userId]?.removeWhere((UserRoleAssignment r) => r.role == role);
  }

  @override
  Future<List<UserRoleAssignment>> replaceRoles(
    String userId,
    List<UserRole> newRoles, {
    UserRole? primaryRole,
  }) async {
    _roles[userId] = newRoles
        .map(
          (UserRole r) => UserRoleAssignment(
            userId: userId,
            role: r,
            isPrimary: r == (primaryRole ?? newRoles.first),
          ),
        )
        .toList();
    return _roles[userId]!;
  }

  @override
  Future<void> setPrimaryRole(String userId, UserRole role) async {}

  @override
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile profile) async {
    _profiles[profile.userId] = profile;
    return profile;
  }

  @override
  Future<UserModel> updateUser(UserModel user) async {
    _users[user.id] = user;
    return user;
  }
}

class _InMemoryPrefsRepository implements UserPreferencesRepository {
  final Map<String, UserPreferences> _prefs = <String, UserPreferences>{};

  @override
  Future<UserPreferences?> getForUser(String userId) async => _prefs[userId];

  @override
  Future<UserPreferences> savePreferences(UserPreferences preferences) async {
    _prefs[preferences.userId] = preferences;
    return preferences;
  }
}

void main() {
  testWidgets(
      'Unauthenticated app routes from Splash to Welcome and Login validation works',
      (WidgetTester tester) async {
    final AuthController controller = AuthController(
      repository: AuthRepository(
        authService: MockAuthService(configured: false),
        sessionManager: InMemorySessionManager(),
        userRepository: _InMemoryUserRepository(),
        preferencesRepository: _InMemoryPrefsRepository(),
      ),
    );

    await tester.pumpWidget(KrishivedaApp(authController: controller));
    await tester.pumpAndSettle();

    expect(find.text(AuthStrings.welcomeHeadline), findsOneWidget);
    expect(find.text(AuthStrings.configMissingBanner), findsOneWidget);

    await tester.tap(find.text(AuthStrings.signIn));
    await tester.pumpAndSettle();

    // Submit empty form to trigger validation errors.
    await tester.tap(find.widgetWithText(FilledButton, AuthStrings.signIn));
    await tester.pump();
    expect(find.text('Please enter your email address.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);
  });
}
