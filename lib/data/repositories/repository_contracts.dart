import '../models/agent_model.dart';
import '../models/base_entity.dart';
import '../models/crop_model.dart';
import '../models/farm_model.dart';
import '../models/finance_model.dart';
import '../models/role_profiles.dart';
import '../models/supporting_models.dart';
import '../models/sync_queue_item.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';

/// Contract for user, multi-role, and role profile persistence.
abstract interface class UserRepository {
  Future<UserModel> createUser(UserModel user, {List<UserRole>? initialRoles});
  Future<UserModel?> findById(String userId);
  Future<UserModel> updateUser(UserModel user);
  Future<void> deleteUser(String userId);
  Future<UserRoleAssignment> assignRole(
    String userId,
    UserRole role, {
    bool isPrimary = false,
    String? badgeLabel,
  });
  Future<List<UserRoleAssignment>> getRolesForUser(String userId);
  Future<List<UserRoleAssignment>> replaceRoles(
    String userId,
    List<UserRole> roles, {
    UserRole? primaryRole,
  });
  Future<void> setPrimaryRole(String userId, UserRole role);
  Future<void> removeRole(String userId, UserRole role);
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile profile);
  Future<FarmerProfile?> getFarmerProfile(String userId);
}

/// Contract for persisting all 7 role-specific profile extensions.
abstract interface class RoleProfileRepository {
  Future<FarmerProfile?> getFarmerProfile(String userId);
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile profile);

  Future<WorkerProfile?> getWorkerProfile(String userId);
  Future<WorkerProfile> saveWorkerProfile(WorkerProfile profile);

  Future<BuyerProfile?> getBuyerProfile(String userId);
  Future<BuyerProfile> saveBuyerProfile(BuyerProfile profile);

  Future<SellerProfile?> getSellerProfile(String userId);
  Future<SellerProfile> saveSellerProfile(SellerProfile profile);

  Future<EquipmentProviderProfile?> getEquipmentProviderProfile(String userId);
  Future<EquipmentProviderProfile> saveEquipmentProviderProfile(
    EquipmentProviderProfile profile,
  );

  Future<ColdStorageProviderProfile?> getColdStorageProviderProfile(
    String userId,
  );
  Future<ColdStorageProviderProfile> saveColdStorageProviderProfile(
    ColdStorageProviderProfile profile,
  );

  Future<ExpertProfile?> getExpertProfile(String userId);
  Future<ExpertProfile> saveExpertProfile(ExpertProfile profile);
}

/// Contract for owner-scoped farm persistence and search.
abstract interface class FarmRepository {
  Future<Farm> createFarm(Farm farm);
  Future<Farm?> findById(String farmId, {required String ownerId});
  Future<List<Farm>> listByOwner(String ownerId);
  Future<List<Farm>> searchByOwner(String ownerId, String query);
  Future<Farm> updateFarm(Farm farm);
  Future<void> deleteFarm(String farmId, {required String ownerId});
}

/// Contract for farm plot persistence under a specific farm and owner.
abstract interface class PlotRepository {
  Future<FarmPlot> createPlot(FarmPlot plot);
  Future<FarmPlot?> findById(String plotId, {required String ownerId});
  Future<List<FarmPlot>> listByFarm(String farmId, {required String ownerId});
  Future<List<FarmPlot>> listByOwner(String ownerId);
  Future<FarmPlot> updatePlot(FarmPlot plot);
  Future<void> deletePlot(String plotId, {required String ownerId});
}

/// Contract for crop records, disease logs, and treatments.
abstract interface class CropRepository {
  Future<CropRecord> createCropRecord(CropRecord record);
  Future<CropRecord?> findById(String cropRecordId, {required String ownerId});
  Future<List<CropRecord>> listByFarm(String farmId, {required String ownerId});
  Future<List<CropRecord>> listByPlot(String plotId, {required String ownerId});
  Future<List<CropRecord>> listByOwner(String ownerId, {String? status});
  Future<List<CropRecord>> searchByOwner(String ownerId, String query);
  Future<CropRecord> updateCropRecord(CropRecord record);
  Future<void> deleteCropRecord(String cropRecordId, {required String ownerId});
  Future<CropDiseaseRecord> addDiseaseRecord(CropDiseaseRecord record);
  Future<List<CropDiseaseRecord>> listDiseasesForCrop(
    String cropRecordId, {
    required String ownerId,
  });
  Future<CropTreatmentRecord> addTreatmentRecord(CropTreatmentRecord record);
  Future<List<CropTreatmentRecord>> listTreatmentsForCrop(
    String cropRecordId, {
    required String ownerId,
  });
  Future<CropGrowthRecord> addGrowthRecord(CropGrowthRecord record);
  Future<List<CropGrowthRecord>> listGrowthRecordsForCrop(
    String cropRecordId, {
    required String ownerId,
  });
  Future<HarvestRecord> addHarvestRecord(HarvestRecord record);
  Future<List<HarvestRecord>> listHarvestsForCrop(
    String cropRecordId, {
    required String ownerId,
  });
  Future<List<HarvestRecord>> listHarvestsByOwner(String ownerId);
}

/// Contract for soil profiles, water sources, and irrigation profiles.
abstract interface class SoilAndWaterRepository {
  Future<SoilProfile> saveSoilProfile(SoilProfile profile);
  Future<List<SoilProfile>> listSoilProfilesByFarm(
    String farmId, {
    required String ownerId,
  });
  Future<WaterSource> saveWaterSource(WaterSource source);
  Future<List<WaterSource>> listWaterSourcesByFarm(
    String farmId, {
    required String ownerId,
  });
  Future<IrrigationProfile> saveIrrigationProfile(IrrigationProfile profile);
  Future<List<IrrigationProfile>> listIrrigationProfilesByFarm(
    String farmId, {
    required String ownerId,
  });
}

/// Contract for precision-safe expense and income persistence (INR paise).
abstract interface class FinanceRepository {
  Future<ExpenseRecord> createExpense(ExpenseRecord expense);
  Future<ExpenseRecord?> findExpenseById(
    String expenseId, {
    required String ownerId,
  });
  Future<List<ExpenseRecord>> listExpensesByFarm(
    String farmId, {
    required String ownerId,
    String? category,
  });
  Future<List<ExpenseRecord>> listExpensesByOwner(String ownerId);
  Future<ExpenseRecord> updateExpense(ExpenseRecord expense);
  Future<void> deleteExpense(String expenseId, {required String ownerId});

  Future<IncomeRecord> createIncome(IncomeRecord income);
  Future<IncomeRecord?> findIncomeById(
    String incomeId, {
    required String ownerId,
  });
  Future<List<IncomeRecord>> listIncomeByFarm(
    String farmId, {
    required String ownerId,
  });
  Future<List<IncomeRecord>> listIncomeByOwner(String ownerId);
  Future<IncomeRecord> updateIncome(IncomeRecord income);
  Future<void> deleteIncome(String incomeId, {required String ownerId});

  Future<int> totalExpensesPaiseByFarm(String farmId, {required String ownerId});
  Future<int> totalIncomePaiseByFarm(String farmId, {required String ownerId});
}

/// Contract for daily farming task management and scheduling queries.
abstract interface class TaskRepository {
  Future<FarmingTask> createTask(FarmingTask task);
  Future<FarmingTask?> findById(String taskId, {required String ownerId});
  Future<List<FarmingTask>> listByFarm(
    String farmId, {
    required String ownerId,
    TaskStatus? status,
  });
  Future<List<FarmingTask>> listByOwner(
    String ownerId, {
    TaskStatus? status,
    TaskPriority? priority,
  });
  Future<List<FarmingTask>> searchByOwner(String ownerId, String query);
  Future<FarmingTask> updateTask(FarmingTask task);
  Future<void> deleteTask(String taskId, {required String ownerId});
}

/// Contract for AI agent activity history and recommendation audit trails.
abstract interface class AgentActivityRepository {
  Future<AgentActivity> logActivity(AgentActivity activity);
  Future<AgentActivity?> findById(String activityId, {required String ownerId});
  Future<List<AgentActivity>> listByOwner(
    String ownerId, {
    String? agentId,
    String? farmId,
  });
  Future<List<AgentActivity>> listByFarm(
    String farmId, {
    required String ownerId,
  });
  Future<AgentActivity> updateActivityStatus(
    String activityId, {
    required String ownerId,
    required String actionStatus,
    String? errorMessage,
  });
}

/// Contract for offline synchronization queue lifecycle (no cloud sync yet).
abstract interface class SyncRepository {
  Future<SyncQueueItem> enqueue(SyncQueueItem item);
  Future<List<SyncQueueItem>> listPending({String? ownerId, int limit = 100});
  Future<List<SyncQueueItem>> listByStatus(
    SyncStatus status, {
    String? ownerId,
  });
  Future<void> markSynced(String queueItemId);
  Future<void> markFailed(String queueItemId, String errorMessage);
  Future<void> markConflict(String queueItemId, String conflictDetails);
  Future<int> countPending({String? ownerId});
  Future<void> purgeSynced();
}

/// Planned repository contract for Phase 4+ marketplace & Waste-to-Wealth.
abstract interface class MarketplaceRepository {
  Future<List<WasteListing>> listActiveWasteListings({String? locationFilter});
  Future<WasteListing> createWasteListing(WasteListing listing);
}

/// Planned repository contract for Phase 3+ Smart Notification Center.
abstract interface class NotificationRepository {
  Future<List<NotificationRecord>> listUnreadForUser(String userId);
  Future<void> markAsRead(String notificationId, {required String ownerId});
}
