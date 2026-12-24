import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/app/krishiveda_app.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/services/profile_photo_storage.dart';
import 'package:krishiveda/core/utils/uuid_generator.dart';
import 'package:krishiveda/data/models/agent_model.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/role_profiles.dart';
import 'package:krishiveda/data/models/task_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/models/user_preferences.dart';
import 'package:krishiveda/data/models/user_role.dart';
import 'package:krishiveda/data/repositories/repository_contracts.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_activity_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_crop_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_task_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_preferences_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:krishiveda/features/auth/data/auth_repository.dart';
import 'package:krishiveda/features/auth/domain/auth_state.dart';
import 'package:krishiveda/features/auth/presentation/auth_controller.dart';
import 'package:krishiveda/features/home/presentation/dashboard_controller.dart';
import 'package:krishiveda/features/profile/presentation/profile_controller.dart';

import '../auth/auth_repository_and_controller_test.dart';
import '../database/test_db_helper.dart';

class _FakeFarmRepo implements FarmRepository {
  final List<Farm> items = <Farm>[];

  @override
  Future<Farm> createFarm(Farm farm) async {
    items.add(farm);
    return farm;
  }

  @override
  Future<void> deleteFarm(String farmId, {required String ownerId}) async {
    items.removeWhere((Farm f) => f.id == farmId && f.ownerId == ownerId);
  }

  @override
  Future<Farm?> findById(String farmId, {required String ownerId}) async =>
      items.cast<Farm?>().firstWhere(
            (Farm? f) => f?.id == farmId && f?.ownerId == ownerId,
            orElse: () => null,
          );

  @override
  Future<List<Farm>> listByOwner(String ownerId) async =>
      items.where((Farm f) => f.ownerId == ownerId).toList();

  @override
  Future<List<Farm>> searchByOwner(String ownerId, String query) async =>
      listByOwner(ownerId);

  @override
  Future<Farm> updateFarm(Farm farm) async {
    final int idx = items.indexWhere((Farm f) => f.id == farm.id);
    if (idx != -1) items[idx] = farm;
    return farm;
  }
}

class _FakePlotRepo implements PlotRepository {
  final List<FarmPlot> items = <FarmPlot>[];

  @override
  Future<FarmPlot> createPlot(FarmPlot plot) async {
    items.add(plot);
    return plot;
  }

  @override
  Future<void> deletePlot(String plotId, {required String ownerId}) async {}

  @override
  Future<FarmPlot?> findById(String plotId, {required String ownerId}) async =>
      null;

  @override
  Future<List<FarmPlot>> listByFarm(
    String farmId, {
    required String ownerId,
  }) async =>
      items
          .where((FarmPlot p) => p.farmId == farmId && p.ownerId == ownerId)
          .toList();

  @override
  Future<List<FarmPlot>> listByOwner(String ownerId) async =>
      items.where((FarmPlot p) => p.ownerId == ownerId).toList();

  @override
  Future<FarmPlot> updatePlot(FarmPlot plot) async => plot;
}

class _FakeCropRepo implements CropRepository {
  @override
  Future<CropDiseaseRecord> addDiseaseRecord(CropDiseaseRecord record) =>
      throw UnimplementedError();
  @override
  Future<CropTreatmentRecord> addTreatmentRecord(CropTreatmentRecord record) =>
      throw UnimplementedError();
  @override
  Future<CropRecord> createCropRecord(CropRecord record) =>
      throw UnimplementedError();
  @override
  Future<void> deleteCropRecord(String cropRecordId, {required String ownerId}) async {}
  @override
  Future<CropRecord?> findById(String cropRecordId, {required String ownerId}) async =>
      null;
  @override
  Future<List<CropDiseaseRecord>> listDiseasesForCrop(
    String cropRecordId, {
    required String ownerId,
  }) async =>
      const <CropDiseaseRecord>[];
  @override
  Future<List<CropRecord>> listByFarm(
    String farmId, {
    required String ownerId,
  }) async =>
      const <CropRecord>[];
  @override
  Future<List<CropRecord>> listByOwner(
    String ownerId, {
    String? status,
  }) async =>
      const <CropRecord>[];
  @override
  Future<List<CropRecord>> listByPlot(
    String plotId, {
    required String ownerId,
  }) async =>
      const <CropRecord>[];
  @override
  Future<List<CropTreatmentRecord>> listTreatmentsForCrop(
    String cropRecordId, {
    required String ownerId,
  }) async =>
      const <CropTreatmentRecord>[];
  @override
  Future<List<CropRecord>> searchByOwner(String ownerId, String query) async =>
      const <CropRecord>[];
  @override
  Future<CropRecord> updateCropRecord(CropRecord record) =>
      throw UnimplementedError();
  @override
  Future<CropGrowthRecord> addGrowthRecord(CropGrowthRecord record) =>
      throw UnimplementedError();
  @override
  Future<List<CropGrowthRecord>> listGrowthRecordsForCrop(
    String cropRecordId, {
    required String ownerId,
  }) async =>
      const <CropGrowthRecord>[];
  @override
  Future<HarvestRecord> addHarvestRecord(HarvestRecord record) =>
      throw UnimplementedError();
  @override
  Future<List<HarvestRecord>> listHarvestsForCrop(
    String cropRecordId, {
    required String ownerId,
  }) async =>
      const <HarvestRecord>[];
  @override
  Future<List<HarvestRecord>> listHarvestsByOwner(String ownerId) async =>
      const <HarvestRecord>[];
}

class _FakeTaskRepo implements TaskRepository {
  @override
  Future<FarmingTask> createTask(FarmingTask task) =>
      throw UnimplementedError();
  @override
  Future<void> deleteTask(String taskId, {required String ownerId}) async {}
  @override
  Future<FarmingTask?> findById(String taskId, {required String ownerId}) async =>
      null;
  @override
  Future<List<FarmingTask>> listByFarm(
    String farmId, {
    required String ownerId,
    TaskStatus? status,
  }) async =>
      const <FarmingTask>[];
  @override
  Future<List<FarmingTask>> listByOwner(
    String ownerId, {
    TaskStatus? status,
    TaskPriority? priority,
  }) async =>
      const <FarmingTask>[];
  @override
  Future<List<FarmingTask>> searchByOwner(String ownerId, String query) async =>
      const <FarmingTask>[];
  @override
  Future<FarmingTask> updateTask(FarmingTask task) =>
      throw UnimplementedError();
}

class _FakeAgentRepo implements AgentActivityRepository {
  @override
  Future<AgentActivity?> findById(
    String activityId, {
    required String ownerId,
  }) async =>
      null;
  @override
  Future<List<AgentActivity>> listByFarm(
    String farmId, {
    required String ownerId,
  }) async =>
      const <AgentActivity>[];
  @override
  Future<List<AgentActivity>> listByOwner(
    String ownerId, {
    String? agentId,
    String? farmId,
  }) async =>
      const <AgentActivity>[];
  @override
  Future<AgentActivity> logActivity(AgentActivity activity) =>
      throw UnimplementedError();
  @override
  Future<AgentActivity> updateActivityStatus(
    String activityId, {
    required String ownerId,
    required String actionStatus,
    String? errorMessage,
  }) =>
      throw UnimplementedError();
}

class _MemPhoto implements ProfilePhotoStorage {
  @override
  Future<void> deletePhotoIfManaged(String? photoPath) async {}
  @override
  Future<String> savePhotoForUser(String userId, String sourceFilePath) async =>
      sourceFilePath;
}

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
  Future<void> removeRole(String userId, UserRole role) async {}
  @override
  Future<List<UserRoleAssignment>> replaceRoles(
    String userId,
    List<UserRole> newRoles, {
    UserRole? primaryRole,
  }) async =>
      roles[userId] ?? const <UserRoleAssignment>[];
  @override
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile p) async => farmer = p;
  @override
  Future<void> setPrimaryRole(String userId, UserRole role) async {}
  @override
  Future<UserModel> updateUser(UserModel user) async => users[user.id] = user;
}

class _MemRoleRepo implements RoleProfileRepository {
  @override
  Future<BuyerProfile?> getBuyerProfile(String userId) async => null;
  @override
  Future<ColdStorageProviderProfile?> getColdStorageProviderProfile(
          String userId) async =>
      null;
  @override
  Future<EquipmentProviderProfile?> getEquipmentProviderProfile(
          String userId) async =>
      null;
  @override
  Future<ExpertProfile?> getExpertProfile(String userId) async => null;
  @override
  Future<FarmerProfile?> getFarmerProfile(String userId) async => null;
  @override
  Future<SellerProfile?> getSellerProfile(String userId) async => null;
  @override
  Future<WorkerProfile?> getWorkerProfile(String userId) async => null;
  @override
  Future<BuyerProfile> saveBuyerProfile(BuyerProfile p) async => p;
  @override
  Future<ColdStorageProviderProfile> saveColdStorageProviderProfile(
          ColdStorageProviderProfile p) async =>
      p;
  @override
  Future<EquipmentProviderProfile> saveEquipmentProviderProfile(
          EquipmentProviderProfile p) async =>
      p;
  @override
  Future<ExpertProfile> saveExpertProfile(ExpertProfile p) async => p;
  @override
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile p) async => p;
  @override
  Future<SellerProfile> saveSellerProfile(SellerProfile p) async => p;
  @override
  Future<WorkerProfile> saveWorkerProfile(WorkerProfile p) async => p;
}

class _MemPrefsRepo implements UserPreferencesRepository {
  final Map<String, UserPreferences> prefs = <String, UserPreferences>{};
  @override
  Future<UserPreferences?> getForUser(String userId) async => prefs[userId];
  @override
  Future<UserPreferences> savePreferences(UserPreferences p) async =>
      prefs[p.userId] = p;
}

void main() {
  test('DashboardController performs real SQLite Farm and Plot CRUD', () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final SqliteUserRepository userRepo = SqliteUserRepository(dbService);
    final SqliteUserPreferencesRepository prefsRepo =
        SqliteUserPreferencesRepository(dbService);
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
    final DashboardController dashboardController = DashboardController(
      authController: authController,
      farmRepository: SqliteFarmRepository(dbService),
      plotRepository: SqlitePlotRepository(dbService),
      cropRepository: SqliteCropRepository(dbService),
      taskRepository: SqliteTaskRepository(dbService),
      agentActivityRepository: SqliteAgentActivityRepository(dbService),
    );

    final String uid = UuidGenerator.v4();
    authService.nextSession = AuthSession(
      user: AuthUser(
        id: uid,
        email: 'farm@krishiveda.org',
        emailVerified: true,
        fullName: 'Darshan',
      ),
      isOnlineVerified: true,
      verifiedAtUtc: DateTime.now().toUtc(),
    );
    await authController.signIn(
      email: 'farm@krishiveda.org',
      password: 'Password123',
    );

    final Farm? created = await dashboardController.createFarm(
      name: 'Sunrise Farm',
      locationName: 'Nashik',
      totalArea: 5.5,
    );
    expect(created, isNotNull);
    expect(dashboardController.state.farms, hasLength(1));

    final FarmPlot? plot = await dashboardController.createPlot(
      farmId: created!.id,
      name: 'Plot North',
      area: 2.0,
    );
    expect(plot, isNotNull);
    expect(dashboardController.state.plotsForFarm(created.id), hasLength(1));

    expect(await dashboardController.deleteFarm(created.id), isTrue);
    expect(dashboardController.state.farms, isEmpty);
  });

  testWidgets(
      'MainShellScreen renders 5 approved tabs, redesigned Home with 6 Farm Essentials, Floating KRISHI AI, Community, Market, and More',
      (WidgetTester tester) async {
    final MockAuthService authService = MockAuthService();
    final InMemorySessionManager sessionManager = InMemorySessionManager();
    final _MemUserRepo userRepo = _MemUserRepo();
    final _MemPrefsRepo prefsRepo = _MemPrefsRepo();

    final String uid = UuidGenerator.v4();
    final UserModel user = UserModel(
      id: uid,
      ownerId: uid,
      fullName: 'Darshan Farmer',
      email: 'darshan@krishiveda.org',
      roleOnboardingCompleted: true,
      profileCompleted: true,
    );
    await userRepo.createUser(user, initialRoles: <UserRole>[UserRole.farmer]);
    await sessionManager.saveSession(
      AuthSession(
        user: AuthUser(
          id: uid,
          email: 'darshan@krishiveda.org',
          emailVerified: true,
          fullName: 'Darshan Farmer',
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
      roleProfileRepository: _MemRoleRepo(),
      preferencesRepository: prefsRepo,
      photoStorage: _MemPhoto(),
    );
    final DashboardController dashboardController = DashboardController(
      authController: authController,
      farmRepository: _FakeFarmRepo(),
      plotRepository: _FakePlotRepo(),
      cropRepository: _FakeCropRepo(),
      taskRepository: _FakeTaskRepo(),
      agentActivityRepository: _FakeAgentRepo(),
    );

    await tester.pumpWidget(
      KrishivedaApp(
        authController: authController,
        profileController: profileController,
        dashboardController: dashboardController,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // Home Tab: Profile Header, Illustrated Weather Card, 6 Farm Essentials, Floating KRISHI AI
    expect(find.textContaining('Darshan Farmer'), findsOneWidget);
    expect(find.text('Farm Weather'), findsOneWidget);
    expect(find.text('Set your farm location'), findsOneWidget);
    expect(find.text('Set Location'), findsOneWidget);
    expect(find.text('Farm Essentials'), findsOneWidget);
    expect(find.text('Agri Equipment'), findsOneWidget);
    expect(find.text('Crop Disease'), findsOneWidget);
    expect(find.text('My Crop'), findsOneWidget);
    expect(find.text('Waste to Value'), findsOneWidget);
    expect(find.text('Smart Irrigation'), findsOneWidget);
    expect(find.text('Govt. Schemes'), findsOneWidget);
    expect(find.text('Ask KRISHI AI'), findsOneWidget);

    // 5 Bottom Navigation Tabs in exact order
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('My Farm'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
    expect(find.text('Market'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);

    // My Farm Tab
    await tester.tap(find.text('My Farm').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('No Farms Registered Yet'), findsOneWidget);

    // Community Tab
    await tester.tap(find.text('Community').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Farmer Community'), findsWidgets);

    // Market Tab (no duplicate Waste to Value or Agri Equipment)
    await tester.tap(find.text('Market').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Agricultural Produce'), findsOneWidget);
    expect(find.text('Buyer Requirements'), findsOneWidget);
    expect(find.text('Live Mandi Prices'), findsOneWidget);
    expect(find.text('Cold Storage Finder'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Worker Hiring'), findsOneWidget);
    expect(find.text('My Transactions'), findsOneWidget);

    // More Tab
    await tester.tap(find.text('More').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Knowledge Hub'), findsOneWidget);
    expect(find.text('Finance and Loans'), findsOneWidget);
    expect(find.text('Sustainability Dashboard'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('About KRISHIVEDA'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);

    // Tap Floating KRISHI AI Assistant -> opens compact Voice Panel -> Full Chat
    await tester.tap(find.text('Ask KRISHI AI'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Full Chat'), findsOneWidget);
    await tester.tap(find.text('Full Chat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('6 Specialized Autonomous Agents'), findsOneWidget);
  });
}
