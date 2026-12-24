/// Database configuration and table/column constants for KRISHIVEDA SQLite.
abstract final class DatabaseConstants {
  /// Local SQLite filename stored in the application documents directory.
  static const String databaseName = 'krishiveda.db';

  /// Current schema version. Increment with a matching migration step.
  static const int schemaVersion = 6;
}

/// Canonical SQLite table names matching future Supabase PostgreSQL tables.
abstract final class DbTables {
  // A. User & Role Management
  static const String users = 'users';
  static const String userRoles = 'user_roles';
  static const String farmerProfiles = 'farmer_profiles';
  static const String workerProfiles = 'worker_profiles';
  static const String buyerProfiles = 'buyer_profiles';
  static const String sellerProfiles = 'seller_profiles';
  static const String equipmentProviderProfiles = 'equipment_provider_profiles';
  static const String coldStorageProviderProfiles =
      'cold_storage_provider_profiles';
  static const String expertProfiles = 'expert_profiles';

  // B. Farm Management
  static const String farms = 'farms';
  static const String farmPlots = 'farm_plots';
  static const String soilProfiles = 'soil_profiles';
  static const String waterSources = 'water_sources';
  static const String irrigationProfiles = 'irrigation_profiles';

  // C. Crop Management
  static const String crops = 'crops';
  static const String cropRecords = 'crop_records';
  static const String cropGrowthRecords = 'crop_growth_records';
  static const String cropDiseaseRecords = 'crop_disease_records';
  static const String cropTreatmentRecords = 'crop_treatment_records';
  static const String harvestRecords = 'harvest_records';

  // D. Financial Management
  static const String expenseRecords = 'expense_records';
  static const String incomeRecords = 'income_records';
  static const String loanRecords = 'loan_records';
  static const String emiRecords = 'emi_records';

  // E. Agricultural Operations
  static const String farmingTasks = 'farming_tasks';
  static const String taskSchedules = 'task_schedules';
  static const String workerAssignments = 'worker_assignments';
  static const String irrigationSchedules = 'irrigation_schedules';

  // F. Marketplace
  static const String produceListings = 'produce_listings';
  static const String wasteListings = 'waste_listings';
  static const String buyerRequirements = 'buyer_requirements';
  static const String equipmentListings = 'equipment_listings';
  static const String coldStorageListings = 'cold_storage_listings';
  static const String marketplaceRequests = 'marketplace_requests';

  // G. AI Agent Infrastructure
  static const String agentActivities = 'agent_activities';
  static const String agentRecommendations = 'agent_recommendations';
  static const String agentActions = 'agent_actions';
  static const String agentExecutionLogs = 'agent_execution_logs';

  // H. Supporting Models
  static const String notificationRecords = 'notification_records';
  static const String weatherCache = 'weather_cache';
  static const String mandiPriceCache = 'mandi_price_cache';
  static const String mandiPriceAlerts = 'mandi_price_alerts';
  static const String youtubeVideoCache = 'youtube_video_cache';
  static const String governmentSchemes = 'government_schemes';
  static const String insuranceRecords = 'insurance_records';
  static const String sustainabilityRecords = 'sustainability_records';
  static const String syncQueueItems = 'sync_queue_items';
  static const String userPreferences = 'user_preferences';
  static const String communityPosts = 'community_posts';
  static const String communityComments = 'community_comments';
}

/// Shared column names enforced across entities.
abstract final class DbColumns {
  static const String id = 'id';
  static const String ownerId = 'owner_id';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
  static const String syncStatus = 'sync_status';
  static const String lastSyncedAt = 'last_synced_at';
  static const String version = 'version';
  static const String isDeleted = 'is_deleted';
}
