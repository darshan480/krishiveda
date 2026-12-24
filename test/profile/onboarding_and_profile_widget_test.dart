import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/app/krishiveda_app.dart';
import 'package:krishiveda/core/services/profile_photo_storage.dart';
import 'package:krishiveda/core/utils/uuid_generator.dart';
import 'package:krishiveda/data/models/role_profiles.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/models/user_preferences.dart';
import 'package:krishiveda/data/models/user_role.dart';
import 'package:krishiveda/data/repositories/repository_contracts.dart';
import 'package:krishiveda/data/repositories/sqlite_user_preferences_repository.dart';
import 'package:krishiveda/features/auth/data/auth_repository.dart';
import 'package:krishiveda/features/auth/domain/auth_state.dart';
import 'package:krishiveda/features/auth/presentation/auth_controller.dart';
import 'package:krishiveda/features/profile/presentation/profile_controller.dart';

import '../auth/auth_repository_and_controller_test.dart';

class _MemUserRepo implements UserRepository {
  final Map<String, UserModel> users = <String, UserModel>{};
  final Map<String, List<UserRoleAssignment>> roles =
      <String, List<UserRoleAssignment>>{};
  FarmerProfile? farmer;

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
    roles.putIfAbsent(userId, () => <UserRoleAssignment>[]).add(a);
    return a;
  }

  @override
  Future<UserModel> createUser(
    UserModel user, {
    List<UserRole>? initialRoles,
  }) async {
    users[user.id] = user;
    for (final UserRole r in initialRoles ?? <UserRole>[user.primaryRole]) {
      await assignRole(user.id, r, isPrimary: r == user.primaryRole);
    }
    return user;
  }

  @override
  Future<void> deleteUser(String userId) async => users.remove(userId);

  @override
  Future<UserModel?> findById(String userId) async => users[userId];

  @override
  Future<FarmerProfile?> getFarmerProfile(String userId) async => farmer;

  @override
  Future<List<UserRoleAssignment>> getRolesForUser(String userId) async =>
      roles[userId] ?? const <UserRoleAssignment>[];

  @override
  Future<void> removeRole(String userId, UserRole role) async {
    roles[userId]?.removeWhere((UserRoleAssignment r) => r.role == role);
  }

  @override
  Future<List<UserRoleAssignment>> replaceRoles(
    String userId,
    List<UserRole> newRoles, {
    UserRole? primaryRole,
  }) async {
    roles[userId] = newRoles
        .map(
          (UserRole r) => UserRoleAssignment(
            userId: userId,
            role: r,
            isPrimary: r == (primaryRole ?? newRoles.first),
          ),
        )
        .toList();
    users[userId] = users[userId]!.copyWith(
      primaryRole: primaryRole ?? newRoles.first,
      roleOnboardingCompleted: true,
    );
    return roles[userId]!;
  }

  @override
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile profile) async =>
      farmer = profile;

  @override
  Future<void> setPrimaryRole(String userId, UserRole role) async {
    users[userId] = users[userId]!.copyWith(primaryRole: role);
  }

  @override
  Future<UserModel> updateUser(UserModel user) async => users[user.id] = user;
}

class _MemRoleProfileRepo implements RoleProfileRepository {
  FarmerProfile? farmer;
  WorkerProfile? worker;
  BuyerProfile? buyer;
  SellerProfile? seller;
  EquipmentProviderProfile? equipment;
  ColdStorageProviderProfile? coldStorage;
  ExpertProfile? expert;

  @override
  Future<BuyerProfile?> getBuyerProfile(String userId) async => buyer;
  @override
  Future<ColdStorageProviderProfile?> getColdStorageProviderProfile(
          String userId) async =>
      coldStorage;
  @override
  Future<EquipmentProviderProfile?> getEquipmentProviderProfile(
          String userId) async =>
      equipment;
  @override
  Future<ExpertProfile?> getExpertProfile(String userId) async => expert;
  @override
  Future<FarmerProfile?> getFarmerProfile(String userId) async => farmer;
  @override
  Future<SellerProfile?> getSellerProfile(String userId) async => seller;
  @override
  Future<WorkerProfile?> getWorkerProfile(String userId) async => worker;
  @override
  Future<BuyerProfile> saveBuyerProfile(BuyerProfile p) async => buyer = p;
  @override
  Future<ColdStorageProviderProfile> saveColdStorageProviderProfile(
          ColdStorageProviderProfile p) async =>
      coldStorage = p;
  @override
  Future<EquipmentProviderProfile> saveEquipmentProviderProfile(
          EquipmentProviderProfile p) async =>
      equipment = p;
  @override
  Future<ExpertProfile> saveExpertProfile(ExpertProfile p) async => expert = p;
  @override
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile p) async => farmer = p;
  @override
  Future<SellerProfile> saveSellerProfile(SellerProfile p) async => seller = p;
  @override
  Future<WorkerProfile> saveWorkerProfile(WorkerProfile p) async => worker = p;
}

class _MemPrefsRepo implements UserPreferencesRepository {
  final Map<String, UserPreferences> prefs = <String, UserPreferences>{};
  @override
  Future<UserPreferences?> getForUser(String userId) async => prefs[userId];
  @override
  Future<UserPreferences> savePreferences(UserPreferences p) async =>
      prefs[p.userId] = p;
}

class _MemPhotoStorage implements ProfilePhotoStorage {
  @override
  Future<void> deletePhotoIfManaged(String? photoPath) async {}
  @override
  Future<String> savePhotoForUser(String userId, String sourceFilePath) async =>
      sourceFilePath;
}

void main() {
  testWidgets(
      'Authenticated new user routes through RoleSelection -> ProfileSetup -> Landing',
      (WidgetTester tester) async {
    final MockAuthService authService = MockAuthService();
    final InMemorySessionManager sessionManager = InMemorySessionManager();
    final _MemUserRepo userRepo = _MemUserRepo();
    final _MemPrefsRepo prefsRepo = _MemPrefsRepo();

    final String uid = UuidGenerator.v4();
    await sessionManager.saveSession(
      AuthSession(
        user: AuthUser(
          id: uid,
          email: 'new@krishiveda.org',
          emailVerified: true,
          fullName: 'Kiran',
        ),
        isOnlineVerified: true,
        verifiedAtUtc: DateTime.now().toUtc(),
      ),
    );
    authService.nextSession = await sessionManager.readSession();

    final AuthController authController = AuthController(
      repository: AuthRepository(
        authService: authService,
        sessionManager: sessionManager,
        userRepository: userRepo,
        preferencesRepository: prefsRepo,
      ),
    );
    final ProfileController profileController = ProfileController(
      authController: authController,
      userRepository: userRepo,
      roleProfileRepository: _MemRoleProfileRepo(),
      preferencesRepository: prefsRepo,
      photoStorage: _MemPhotoStorage(),
    );

    await tester.pumpWidget(
      KrishivedaApp(
        authController: authController,
        profileController: profileController,
      ),
    );
    await tester.pumpAndSettle();

    // Lands on RoleSelectionScreen because roleOnboardingCompleted == false.
    expect(find.text('Select Your Roles'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Agricultural Expert'), 200);
    expect(find.text('Cold Storage Provider'), findsOneWidget);
    expect(find.text('Agricultural Expert'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 800));
    await tester.pumpAndSettle();

    // Deselect default Farmer role and verify >= 1 role validation.
    await tester.tap(find.text('Farmer'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pump();
    expect(
      find.text('Please select at least one role to continue.'),
      findsOneWidget,
    );

    // Select Farmer + Buyer and continue to ProfileSetupScreen.
    await tester.tap(find.text('Farmer'));
    await tester.tap(find.text('Buyer'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Complete Your Profile'), findsOneWidget);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Complete Setup'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Complete Setup'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome, Kiran'), findsOneWidget);
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Manage Roles'), findsOneWidget);
  });
}
