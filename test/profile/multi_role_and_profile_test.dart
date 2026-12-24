import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/app/navigation/app_routes.dart';
import 'package:krishiveda/core/database/database_constants.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/errors/database_exceptions.dart';
import 'package:krishiveda/core/services/profile_photo_storage.dart';
import 'package:krishiveda/core/utils/uuid_generator.dart';
import 'package:krishiveda/data/models/role_profiles.dart';
import 'package:krishiveda/data/models/sync_queue_item.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/models/user_role.dart';
import 'package:krishiveda/data/repositories/sqlite_role_profile_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_sync_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_preferences_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:krishiveda/features/auth/data/auth_repository.dart';
import 'package:krishiveda/features/auth/domain/auth_state.dart';
import 'package:krishiveda/features/auth/presentation/auth_controller.dart';
import 'package:krishiveda/features/profile/presentation/profile_controller.dart';

import '../auth/auth_repository_and_controller_test.dart';
import '../database/test_db_helper.dart';

class _NoOpPhotoStorage implements ProfilePhotoStorage {
  @override
  Future<void> deletePhotoIfManaged(String? photoPath) async {}

  @override
  Future<String> savePhotoForUser(String userId, String sourceFilePath) async =>
      '/app_docs/profile_photos/$userId.jpg';
}

void main() {
  test('Multi-role assignment, switching, removal, and all 7 role profiles persist with sync queue',
      () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final SqliteUserRepository userRepo = SqliteUserRepository(dbService);
    final SqliteRoleProfileRepository roleProfileRepo =
        SqliteRoleProfileRepository(dbService);
    final SqliteUserPreferencesRepository prefsRepo =
        SqliteUserPreferencesRepository(dbService);
    final SqliteSyncRepository syncRepo = SqliteSyncRepository(dbService);

    final MockAuthService authService = MockAuthService();
    final InMemorySessionManager sessionManager = InMemorySessionManager();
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
      roleProfileRepository: roleProfileRepo,
      preferencesRepository: prefsRepo,
      photoStorage: _NoOpPhotoStorage(),
    );

    final String userId = UuidGenerator.v4();
    authService.nextSession = AuthSession(
      user: AuthUser(
        id: userId,
        email: 'multi@krishiveda.org',
        emailVerified: true,
        fullName: 'Darshan Farmer',
      ),
      isOnlineVerified: true,
      verifiedAtUtc: DateTime.now().toUtc(),
    );

    await authController.signIn(
      email: 'multi@krishiveda.org',
      password: 'Password123',
    );
    await profileController.loadCurrentUser();

    // New user starts with incomplete onboarding.
    expect(profileController.state.needsRoleSelection, isTrue);
    expect(
      AppRoutes.resolvePostAuthRoute(profileController),
      AppRoutes.roleSelection,
    );

    // Assign all 7 roles; self-declared status must default to unverified.
    final bool savedRoles = await profileController.saveRoles(
      UserRole.values,
      activeRole: UserRole.farmer,
    );
    expect(savedRoles, isTrue);
    expect(profileController.state.roles, hasLength(7));
    expect(
      profileController.state.roles.every(
        (UserRoleAssignment r) =>
            r.verificationStatus == RoleVerificationStatus.unverified,
      ),
      isTrue,
    );
    expect(profileController.state.needsRoleSelection, isFalse);
    expect(
      AppRoutes.resolvePostAuthRoute(profileController),
      AppRoutes.profileSetup,
    );

    // Save common profile + preferences (Marathi + Dark mode).
    final bool savedProfile = await profileController.saveCommonProfile(
      fullName: 'Darshan Rane',
      phone: '+919876543210',
      stateName: 'Maharashtra',
      district: 'Nashik',
      villageOrCity: 'Niphad',
      preferredLanguage: 'mr',
      photoPath: '/app_docs/profile_photos/$userId.jpg',
    );
    expect(savedProfile, isTrue);
    expect(profileController.state.needsProfileSetup, isFalse);
    expect(
      AppRoutes.resolvePostAuthRoute(profileController),
      AppRoutes.authenticatedHome,
    );

    await profileController.updatePreferences(
      preferredLocale: 'mr',
      themeMode: 'dark',
      notificationsEnabled: false,
    );
    expect(profileController.state.themeMode, ThemeMode.dark);
    expect(profileController.state.locale, const Locale('mr'));
    expect(profileController.state.preferences?.notificationsEnabled, isFalse);

    // Switch active role.
    await profileController.switchActiveRole(UserRole.agriculturalExpert);
    expect(profileController.state.activeRole, UserRole.agriculturalExpert);

    // Save all 7 role-specific profiles.
    expect(
      await profileController.saveFarmerProfile(
        FarmerProfile(
          userId: userId,
          experienceYears: 8,
          primaryCrops: 'Grapes, Onion',
          approxLandArea: 6.5,
          primaryFarmingType: 'Organic',
        ),
      ),
      isTrue,
    );
    expect(
      await profileController.saveWorkerProfile(
        WorkerProfile(
          userId: userId,
          skillsSummary: 'Pruning, Drip Irrigation',
          experienceYears: 5,
          dailyWagePaise: 55000,
          preferredLocation: 'Nashik',
        ),
      ),
      isTrue,
    );
    expect(
      await profileController.saveBuyerProfile(
        BuyerProfile(
          userId: userId,
          businessName: 'Sahyadri Fresh Mart',
          preferredCommodities: 'Tomato, Onion',
          preferredLocation: 'Pune',
          approxPurchaseQty: '2 tons/week',
        ),
      ),
      isTrue,
    );
    expect(
      await profileController.saveSellerProfile(
        SellerProfile(
          userId: userId,
          storeName: 'Kisan Agro Inputs',
          supplyCategories: 'Seeds, Bio-fertilizers',
          serviceLocations: 'Nashik, Sinnar',
        ),
      ),
      isTrue,
    );
    expect(
      await profileController.saveEquipmentProfile(
        EquipmentProviderProfile(
          userId: userId,
          fleetSummary: 'Tractor, Rotavator',
          serviceArea: 'Niphad Taluka',
        ),
      ),
      isTrue,
    );
    expect(
      await profileController.saveColdStorageProfile(
        ColdStorageProviderProfile(
          userId: userId,
          facilityName: 'Godavari Cold Chain',
          totalCapacityTons: 120,
          supportedCommodities: 'Grapes, Pomegranate',
          facilityLocation: 'Pimpalgaon',
        ),
      ),
      isTrue,
    );
    expect(
      await profileController.saveExpertProfile(
        ExpertProfile(
          userId: userId,
          specialization: 'Horticulture',
          qualification: 'M.Sc. Agriculture',
          experienceYears: 10,
          languagesSpoken: 'Marathi, Hindi, English',
        ),
      ),
      isTrue,
    );

    // Remove roles down to 1, then verify removing the last role is rejected.
    for (final UserRole r in UserRole.values.skip(1)) {
      expect(await profileController.removeRole(r), isTrue);
    }
    expect(profileController.state.roles, hasLength(1));
    expect(
      await profileController.removeRole(UserRole.farmer),
      isFalse,
    );
    expect(
      () => userRepo.removeRole(userId, UserRole.farmer),
      throwsA(isA<ValidationException>()),
    );

    // Sync queue recorded local profile & role mutations atomically.
    final List<SyncQueueItem> pending =
        await syncRepo.listPending(ownerId: userId);
    expect(pending, isNotEmpty);
    expect(
      pending.any((SyncQueueItem i) => i.entityType == DbTables.farmerProfiles),
      isTrue,
    );
    expect(
      pending.any((SyncQueueItem i) => i.entityType == DbTables.userPreferences),
      isTrue,
    );
  });

  test('Offline profile access, persistence across reopen, and ownership isolation work',
      () async {
    final Directory tempDir = await createTempDbDir();
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final String userA = UuidGenerator.v4();
    final String userB = UuidGenerator.v4();
    final MockAuthService authService = MockAuthService();
    final InMemorySessionManager sessionManager = InMemorySessionManager();

    // First session: User A signs in online and completes onboarding.
    final SqliteDatabaseService firstDb = await openFileTestDb(tempDir);
    final AuthController firstAuth = AuthController(
      repository: AuthRepository(
        authService: authService,
        sessionManager: sessionManager,
        userRepository: SqliteUserRepository(firstDb),
        preferencesRepository: SqliteUserPreferencesRepository(firstDb),
      ),
    );
    final ProfileController firstProfile = ProfileController(
      authController: firstAuth,
      userRepository: SqliteUserRepository(firstDb),
      roleProfileRepository: SqliteRoleProfileRepository(firstDb),
      preferencesRepository: SqliteUserPreferencesRepository(firstDb),
      photoStorage: _NoOpPhotoStorage(),
    );

    authService.nextSession = AuthSession(
      user: AuthUser(
        id: userA,
        email: 'a@krishiveda.org',
        emailVerified: true,
        fullName: 'User A',
      ),
      isOnlineVerified: true,
      verifiedAtUtc: DateTime.now().toUtc(),
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 2)),
    );
    await firstAuth.signIn(email: 'a@krishiveda.org', password: 'Password123');
    await firstProfile.loadCurrentUser();
    await firstProfile.saveRoles(<UserRole>[UserRole.farmer, UserRole.buyer]);
    await firstProfile.saveCommonProfile(
      fullName: 'User A Updated',
      stateName: 'Gujarat',
      preferredLanguage: 'hi',
    );
    await firstDb.close();

    // Second session (offline): Reopen DB and restore User A offline.
    final SqliteDatabaseService secondDb = await openFileTestDb(tempDir);
    addTearDown(secondDb.close);

    authService.throwOnRefresh = true;
    final AuthController offlineAuth = AuthController(
      repository: AuthRepository(
        authService: authService,
        sessionManager: sessionManager,
        userRepository: SqliteUserRepository(secondDb),
        preferencesRepository: SqliteUserPreferencesRepository(secondDb),
      ),
    );
    final ProfileController offlineProfile = ProfileController(
      authController: offlineAuth,
      userRepository: SqliteUserRepository(secondDb),
      roleProfileRepository: SqliteRoleProfileRepository(secondDb),
      preferencesRepository: SqliteUserPreferencesRepository(secondDb),
      photoStorage: _NoOpPhotoStorage(),
    );

    await offlineAuth.initialize();
    expect(offlineAuth.state.status, AuthStatus.authenticatedOffline);
    await offlineProfile.loadCurrentUser();

    // Returning user bypasses onboarding and loads persisted profile offline.
    expect(offlineProfile.state.user?.fullName, 'User A Updated');
    expect(offlineProfile.state.user?.state, 'Gujarat');
    expect(
      AppRoutes.resolvePostAuthRoute(offlineProfile),
      AppRoutes.authenticatedHome,
    );

    // Offline user can switch roles and update preferences locally.
    expect(await offlineProfile.switchActiveRole(UserRole.buyer), isTrue);
    expect(offlineProfile.state.activeRole, UserRole.buyer);

    // Ownership isolation: User B cannot read User A's profile.
    authService.throwOnRefresh = false;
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
    await offlineAuth.signIn(email: 'b@krishiveda.org', password: 'Password456');
    await offlineProfile.loadCurrentUser();
    expect(offlineProfile.state.user?.id, userB);
    expect(offlineProfile.state.user?.state, isNull);
    expect(offlineProfile.state.roles, hasLength(1));
  });
}
