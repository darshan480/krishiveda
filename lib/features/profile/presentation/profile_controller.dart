import 'package:flutter/material.dart';

import '../../../core/errors/auth_exceptions.dart';
import '../../../core/errors/database_exceptions.dart';
import '../../../core/services/profile_photo_storage.dart';
import '../../../data/models/role_profiles.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/user_preferences.dart';
import '../../../data/models/user_role.dart';
import '../../../data/repositories/repository_contracts.dart';
import '../../../data/repositories/sqlite_user_preferences_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import 'role_ui_helpers.dart';

/// State container for multi-role profiles, onboarding status, and preferences.
class ProfileState {
  const ProfileState({
    this.user,
    this.roles = const <UserRoleAssignment>[],
    this.preferences,
    this.farmerProfile,
    this.workerProfile,
    this.buyerProfile,
    this.sellerProfile,
    this.equipmentProfile,
    this.coldStorageProfile,
    this.expertProfile,
    this.isLoading = false,
    this.errorMessage,
    this.infoMessage,
  });

  final UserModel? user;
  final List<UserRoleAssignment> roles;
  final UserPreferences? preferences;
  final FarmerProfile? farmerProfile;
  final WorkerProfile? workerProfile;
  final BuyerProfile? buyerProfile;
  final SellerProfile? sellerProfile;
  final EquipmentProviderProfile? equipmentProfile;
  final ColdStorageProviderProfile? coldStorageProfile;
  final ExpertProfile? expertProfile;
  final bool isLoading;
  final String? errorMessage;
  final String? infoMessage;

  UserRole get activeRole {
    final String? prefId = preferences?.activeRoleId;
    if (prefId != null && prefId.isNotEmpty) {
      final UserRole candidate = UserRole.fromId(prefId);
      if (roles.any((UserRoleAssignment r) => r.role == candidate)) {
        return candidate;
      }
    }
    final UserRoleAssignment? primary = roles
        .where((UserRoleAssignment r) => r.isPrimary)
        .cast<UserRoleAssignment?>()
        .firstWhere((_) => true, orElse: () => null);
    return primary?.role ?? user?.primaryRole ?? UserRole.farmer;
  }

  ThemeMode get themeMode =>
      PreferenceMappers.themeModeFromString(preferences?.themeMode);

  Locale get locale => Locale(preferences?.preferredLocale ?? 'en');

  bool get needsRoleSelection => !(user?.roleOnboardingCompleted ?? false);
  bool get needsProfileSetup => !(user?.profileCompleted ?? false);

  bool hasRoleProfile(UserRole role) {
    switch (role) {
      case UserRole.farmer:
        return farmerProfile != null;
      case UserRole.farmWorker:
        return workerProfile != null;
      case UserRole.buyer:
        return buyerProfile != null;
      case UserRole.sellerSupplier:
        return sellerProfile != null;
      case UserRole.equipmentProvider:
        return equipmentProfile != null;
      case UserRole.coldStorageProvider:
        return coldStorageProfile != null;
      case UserRole.agriculturalExpert:
        return expertProfile != null;
    }
  }

  ProfileState copyWith({
    UserModel? user,
    List<UserRoleAssignment>? roles,
    UserPreferences? preferences,
    FarmerProfile? farmerProfile,
    WorkerProfile? workerProfile,
    BuyerProfile? buyerProfile,
    SellerProfile? sellerProfile,
    EquipmentProviderProfile? equipmentProfile,
    ColdStorageProviderProfile? coldStorageProfile,
    ExpertProfile? expertProfile,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return ProfileState(
      user: user ?? this.user,
      roles: roles ?? this.roles,
      preferences: preferences ?? this.preferences,
      farmerProfile: farmerProfile ?? this.farmerProfile,
      workerProfile: workerProfile ?? this.workerProfile,
      buyerProfile: buyerProfile ?? this.buyerProfile,
      sellerProfile: sellerProfile ?? this.sellerProfile,
      equipmentProfile: equipmentProfile ?? this.equipmentProfile,
      coldStorageProfile: coldStorageProfile ?? this.coldStorageProfile,
      expertProfile: expertProfile ?? this.expertProfile,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

/// Manages local-first multi-role profile operations and user preferences.
class ProfileController extends ChangeNotifier {
  ProfileController({
    required this.authController,
    required this.userRepository,
    required this.roleProfileRepository,
    required this.preferencesRepository,
    required this.photoStorage,
  });

  final AuthController authController;
  final UserRepository userRepository;
  final RoleProfileRepository roleProfileRepository;
  final UserPreferencesRepository preferencesRepository;
  final ProfilePhotoStorage photoStorage;

  ProfileState _state = const ProfileState();
  ProfileState get state => _state;

  String _requireAuthorizedUserId() {
    final String? uid = authController.state.activeUserId;
    if (!authController.state.isAuthenticated || uid == null) {
      throw const AppAuthException(
        AuthErrorCode.sessionExpired,
        'You must be signed in to access or modify your profile.',
      );
    }
    return uid;
  }

  /// Loads the authenticated user's profile, roles, preferences, and role
  /// extensions from local SQLite.
  Future<void> loadCurrentUser() async {
    final String? uid = authController.state.activeUserId;
    if (!authController.state.isAuthenticated || uid == null) {
      _state = const ProfileState();
      notifyListeners();
      return;
    }

    _emit(_state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    try {
      final UserModel? user = await userRepository.findById(uid);
      final List<UserRoleAssignment> roles =
          await userRepository.getRolesForUser(uid);
      final UserPreferences? prefs =
          await preferencesRepository.getForUser(uid);
      final FarmerProfile? farmer =
          await roleProfileRepository.getFarmerProfile(uid);
      final WorkerProfile? worker =
          await roleProfileRepository.getWorkerProfile(uid);
      final BuyerProfile? buyer =
          await roleProfileRepository.getBuyerProfile(uid);
      final SellerProfile? seller =
          await roleProfileRepository.getSellerProfile(uid);
      final EquipmentProviderProfile? equipment =
          await roleProfileRepository.getEquipmentProviderProfile(uid);
      final ColdStorageProviderProfile? coldStorage =
          await roleProfileRepository.getColdStorageProviderProfile(uid);
      final ExpertProfile? expert =
          await roleProfileRepository.getExpertProfile(uid);

      _emit(
        ProfileState(
          user: user,
          roles: roles,
          preferences: prefs,
          farmerProfile: farmer,
          workerProfile: worker,
          buyerProfile: buyer,
          sellerProfile: seller,
          equipmentProfile: equipment,
          coldStorageProfile: coldStorage,
          expertProfile: expert,
          isLoading: false,
        ),
      );
    } catch (error) {
      _emit(
        _state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load profile: $error',
        ),
      );
    }
  }

  Future<bool> saveRoles(
    List<UserRole> roles, {
    UserRole? activeRole,
  }) async {
    _emit(_state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    try {
      final String uid = _requireAuthorizedUserId();
      final List<UserRoleAssignment> updatedRoles =
          await userRepository.replaceRoles(
        uid,
        roles,
        primaryRole: activeRole,
      );
      final UserModel? refreshedUser = await userRepository.findById(uid);
      final UserRole resolvedActive =
          activeRole ?? refreshedUser?.primaryRole ?? roles.first;

      final UserPreferences currentPrefs = _state.preferences ??
          UserPreferences(
            userId: uid,
            preferredLocale: refreshedUser?.preferredLanguage ?? 'en',
          );
      final UserPreferences savedPrefs =
          await preferencesRepository.savePreferences(
        currentPrefs.copyWith(activeRoleId: resolvedActive.id),
      );

      _emit(
        _state.copyWith(
          user: refreshedUser,
          roles: updatedRoles,
          preferences: savedPrefs,
          isLoading: false,
          infoMessage: 'Roles updated.',
        ),
      );
      return true;
    } on ValidationException catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.message));
      return false;
    } catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.toString()));
      return false;
    }
  }

  Future<bool> switchActiveRole(UserRole role) async {
    _emit(_state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    try {
      final String uid = _requireAuthorizedUserId();
      await userRepository.setPrimaryRole(uid, role);
      final List<UserRoleAssignment> updatedRoles =
          await userRepository.getRolesForUser(uid);
      final UserModel? refreshedUser = await userRepository.findById(uid);

      final UserPreferences currentPrefs =
          _state.preferences ?? UserPreferences(userId: uid);
      final UserPreferences savedPrefs =
          await preferencesRepository.savePreferences(
        currentPrefs.copyWith(activeRoleId: role.id),
      );

      _emit(
        _state.copyWith(
          user: refreshedUser,
          roles: updatedRoles,
          preferences: savedPrefs,
          isLoading: false,
          infoMessage: 'Active role switched to ${role.displayName}.',
        ),
      );
      return true;
    } on ValidationException catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.message));
      return false;
    } catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.toString()));
      return false;
    }
  }

  Future<bool> removeRole(UserRole role) async {
    _emit(_state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    try {
      final String uid = _requireAuthorizedUserId();
      await userRepository.removeRole(uid, role);
      final List<UserRoleAssignment> updatedRoles =
          await userRepository.getRolesForUser(uid);
      final UserModel? refreshedUser = await userRepository.findById(uid);

      final UserPreferences currentPrefs =
          _state.preferences ?? UserPreferences(userId: uid);
      final UserPreferences savedPrefs =
          await preferencesRepository.savePreferences(
        currentPrefs.copyWith(
          activeRoleId: refreshedUser?.primaryRole.id ??
              updatedRoles.first.role.id,
        ),
      );

      _emit(
        _state.copyWith(
          user: refreshedUser,
          roles: updatedRoles,
          preferences: savedPrefs,
          isLoading: false,
          infoMessage: 'Removed ${role.displayName} role.',
        ),
      );
      return true;
    } on ValidationException catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.message));
      return false;
    } catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.toString()));
      return false;
    }
  }

  Future<bool> saveCommonProfile({
    required String fullName,
    String? phone,
    String? stateName,
    String? district,
    String? villageOrCity,
    required String preferredLanguage,
    String? photoPath,
    bool markCompleted = true,
  }) async {
    _emit(_state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    try {
      final String uid = _requireAuthorizedUserId();
      final UserModel? existing = await userRepository.findById(uid);
      if (existing == null) {
        throw const AppDatabaseException('Local user record not found.');
      }

      final UserModel updated = await userRepository.updateUser(
        existing.copyWith(
          fullName: fullName.trim(),
          phone: phone?.trim().isEmpty ?? true ? null : phone!.trim(),
          state: stateName?.trim().isEmpty ?? true ? null : stateName!.trim(),
          district: district?.trim().isEmpty ?? true ? null : district!.trim(),
          villageOrCity: villageOrCity?.trim().isEmpty ?? true
              ? null
              : villageOrCity!.trim(),
          preferredLanguage: preferredLanguage,
          photoPath: photoPath ?? existing.photoPath,
          profileCompleted: markCompleted || existing.profileCompleted,
        ),
      );

      final UserPreferences currentPrefs =
          _state.preferences ?? UserPreferences(userId: uid);
      final UserPreferences savedPrefs =
          await preferencesRepository.savePreferences(
        currentPrefs.copyWith(preferredLocale: preferredLanguage),
      );

      _emit(
        _state.copyWith(
          user: updated,
          preferences: savedPrefs,
          isLoading: false,
          infoMessage: 'Profile saved.',
        ),
      );
      return true;
    } on ValidationException catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.message));
      return false;
    } catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.toString()));
      return false;
    }
  }

  Future<String?> storeProfilePhoto(String sourcePath) async {
    final String uid = _requireAuthorizedUserId();
    final String? previousPath = _state.user?.photoPath;
    final String savedPath =
        await photoStorage.savePhotoForUser(uid, sourcePath);
    if (previousPath != null && previousPath != savedPath) {
      await photoStorage.deletePhotoIfManaged(previousPath);
    }
    return savedPath;
  }

  Future<bool> saveFarmerProfile(FarmerProfile profile) async {
    return _saveRoleSpecific<FarmerProfile>(
      () => roleProfileRepository.saveFarmerProfile(profile),
      (FarmerProfile saved) => _state.copyWith(farmerProfile: saved),
    );
  }

  Future<bool> saveWorkerProfile(WorkerProfile profile) async {
    return _saveRoleSpecific<WorkerProfile>(
      () => roleProfileRepository.saveWorkerProfile(profile),
      (WorkerProfile saved) => _state.copyWith(workerProfile: saved),
    );
  }

  Future<bool> saveBuyerProfile(BuyerProfile profile) async {
    return _saveRoleSpecific<BuyerProfile>(
      () => roleProfileRepository.saveBuyerProfile(profile),
      (BuyerProfile saved) => _state.copyWith(buyerProfile: saved),
    );
  }

  Future<bool> saveSellerProfile(SellerProfile profile) async {
    return _saveRoleSpecific<SellerProfile>(
      () => roleProfileRepository.saveSellerProfile(profile),
      (SellerProfile saved) => _state.copyWith(sellerProfile: saved),
    );
  }

  Future<bool> saveEquipmentProfile(EquipmentProviderProfile profile) async {
    return _saveRoleSpecific<EquipmentProviderProfile>(
      () => roleProfileRepository.saveEquipmentProviderProfile(profile),
      (EquipmentProviderProfile saved) =>
          _state.copyWith(equipmentProfile: saved),
    );
  }

  Future<bool> saveColdStorageProfile(
    ColdStorageProviderProfile profile,
  ) async {
    return _saveRoleSpecific<ColdStorageProviderProfile>(
      () => roleProfileRepository.saveColdStorageProviderProfile(profile),
      (ColdStorageProviderProfile saved) =>
          _state.copyWith(coldStorageProfile: saved),
    );
  }

  Future<bool> saveExpertProfile(ExpertProfile profile) async {
    return _saveRoleSpecific<ExpertProfile>(
      () => roleProfileRepository.saveExpertProfile(profile),
      (ExpertProfile saved) => _state.copyWith(expertProfile: saved),
    );
  }

  Future<bool> _saveRoleSpecific<T>(
    Future<T> Function() saveOp,
    ProfileState Function(T saved) onSaved,
  ) async {
    _emit(_state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    try {
      _requireAuthorizedUserId();
      final T saved = await saveOp();
      _emit(
        onSaved(saved).copyWith(
          isLoading: false,
          infoMessage: 'Role profile updated.',
        ),
      );
      return true;
    } on ValidationException catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.message));
      return false;
    } catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.toString()));
      return false;
    }
  }

  Future<bool> updatePreferences({
    String? preferredLocale,
    String? themeMode,
    bool? notificationsEnabled,
    bool? voiceAlertsEnabled,
    bool? offlineModeOnly,
  }) async {
    _emit(_state.copyWith(isLoading: true, clearError: true, clearInfo: true));
    try {
      final String uid = _requireAuthorizedUserId();
      final UserPreferences current =
          _state.preferences ?? UserPreferences(userId: uid);
      final UserPreferences saved = await preferencesRepository.savePreferences(
        current.copyWith(
          preferredLocale: preferredLocale,
          themeMode: themeMode,
          notificationsEnabled: notificationsEnabled,
          voiceAlertsEnabled: voiceAlertsEnabled,
          offlineModeOnly: offlineModeOnly,
        ),
      );

      UserModel? updatedUser = _state.user;
      if (preferredLocale != null &&
          updatedUser != null &&
          updatedUser.preferredLanguage != preferredLocale) {
        updatedUser = await userRepository.updateUser(
          updatedUser.copyWith(preferredLanguage: preferredLocale),
        );
      }

      _emit(
        _state.copyWith(
          user: updatedUser,
          preferences: saved,
          isLoading: false,
          infoMessage: 'Preferences saved.',
        ),
      );
      return true;
    } catch (error) {
      _emit(_state.copyWith(isLoading: false, errorMessage: error.toString()));
      return false;
    }
  }

  void clear() {
    _state = const ProfileState();
    notifyListeners();
  }

  void _emit(ProfileState next) {
    _state = next;
    notifyListeners();
  }
}
