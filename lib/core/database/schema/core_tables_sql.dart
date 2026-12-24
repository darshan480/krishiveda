import '../database_constants.dart';

/// DDL statements for core domain tables:
/// A. User & Role Management
/// B. Farm Management
/// C. Crop Management
/// D. Financial Management
/// E. Agricultural Operations
abstract final class CoreTablesSql {
  static const String _syncColumns = '''
    owner_id TEXT NOT NULL,
    sync_status TEXT NOT NULL DEFAULT 'pending',
    last_synced_at TEXT,
    version INTEGER NOT NULL DEFAULT 1,
    is_deleted INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  ''';

  static final List<String> createStatements = <String>[
    // A. User and Role Management (no passwords or auth secrets stored)
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.users} (
      id TEXT PRIMARY KEY,
      full_name TEXT NOT NULL,
      phone TEXT,
      email TEXT,
      photo_path TEXT,
      state TEXT,
      district TEXT,
      village_or_city TEXT,
      preferred_language TEXT NOT NULL DEFAULT 'en',
      primary_role TEXT NOT NULL DEFAULT 'farmer',
      profile_completed INTEGER NOT NULL DEFAULT 0,
      role_onboarding_completed INTEGER NOT NULL DEFAULT 0,
      is_active INTEGER NOT NULL DEFAULT 1,
      $_syncColumns
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.userRoles} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      role_id TEXT NOT NULL,
      badge_label TEXT,
      verification_status TEXT NOT NULL DEFAULT 'unverified',
      is_primary INTEGER NOT NULL DEFAULT 0,
      assigned_at TEXT NOT NULL,
      $_syncColumns,
      UNIQUE(user_id, role_id),
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.farmerProfiles} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      experience_years INTEGER,
      primary_crops TEXT,
      approx_land_area REAL,
      land_area_unit TEXT DEFAULT 'acre',
      primary_farming_type TEXT,
      district TEXT,
      state TEXT,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.workerProfiles} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      skills_summary TEXT,
      experience_years INTEGER,
      daily_wage_paise INTEGER,
      is_available INTEGER NOT NULL DEFAULT 1,
      preferred_location TEXT,
      service_radius_km REAL,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.buyerProfiles} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      business_name TEXT,
      buyer_category TEXT,
      preferred_commodities TEXT,
      preferred_location TEXT,
      approx_purchase_qty TEXT,
      accepts_agri_waste INTEGER NOT NULL DEFAULT 0,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.sellerProfiles} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      store_name TEXT,
      license_number TEXT,
      supply_categories TEXT,
      service_locations TEXT,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.equipmentProviderProfiles} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      fleet_summary TEXT,
      is_available INTEGER NOT NULL DEFAULT 1,
      service_area TEXT,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.coldStorageProviderProfiles} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      facility_name TEXT,
      total_capacity_tons REAL,
      supported_commodities TEXT,
      facility_location TEXT,
      temperature_range_c TEXT,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.expertProfiles} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      specialization TEXT,
      qualification TEXT,
      experience_years INTEGER,
      languages_spoken TEXT,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',

    // B. Farm Management
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.farms} (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      location_name TEXT NOT NULL,
      district TEXT,
      state TEXT,
      latitude REAL,
      longitude REAL,
      total_area REAL NOT NULL,
      area_unit TEXT NOT NULL DEFAULT 'acre',
      farming_method TEXT,
      ownership_type TEXT,
      photo_path TEXT,
      soil_type TEXT,
      primary_water_source TEXT,
      notes TEXT,
      is_archived INTEGER NOT NULL DEFAULT 0,
      $_syncColumns,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.farmPlots} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      name TEXT NOT NULL,
      area REAL NOT NULL,
      area_unit TEXT NOT NULL DEFAULT 'acre',
      soil_type TEXT,
      soil_ph REAL,
      nitrogen_kg_ha REAL,
      phosphorus_kg_ha REAL,
      potassium_kg_ha REAL,
      irrigation_method TEXT,
      latitude REAL,
      longitude REAL,
      notes TEXT,
      is_archived INTEGER NOT NULL DEFAULT 0,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.soilProfiles} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      plot_id TEXT,
      soil_type TEXT NOT NULL,
      ph REAL,
      organic_carbon_pct REAL,
      moisture_pct REAL,
      nitrogen_kg_ha REAL,
      phosphorus_kg_ha REAL,
      potassium_kg_ha REAL,
      tested_at TEXT,
      source_notes TEXT,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (plot_id) REFERENCES ${DbTables.farmPlots}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.waterSources} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      source_type TEXT NOT NULL,
      availability_status TEXT NOT NULL DEFAULT 'seasonal',
      capacity_liters REAL,
      water_quality_notes TEXT,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.irrigationProfiles} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      plot_id TEXT,
      water_source_id TEXT,
      method TEXT NOT NULL,
      efficiency_pct REAL,
      last_irrigated_at TEXT,
      planned_irrigation_at TEXT,
      water_usage_liters REAL,
      notes TEXT,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (plot_id) REFERENCES ${DbTables.farmPlots}(id) ON DELETE SET NULL,
      FOREIGN KEY (water_source_id) REFERENCES ${DbTables.waterSources}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',

    // C. Crop Management
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.crops} (
      id TEXT PRIMARY KEY,
      common_name TEXT NOT NULL,
      scientific_name TEXT,
      category TEXT NOT NULL,
      typical_duration_days INTEGER,
      ideal_ph_min REAL,
      ideal_ph_max REAL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.cropRecords} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      plot_id TEXT NOT NULL,
      crop_id TEXT,
      crop_name TEXT NOT NULL,
      variety TEXT,
      sowing_date TEXT NOT NULL,
      cultivated_area REAL,
      area_unit TEXT NOT NULL DEFAULT 'acre',
      season TEXT NOT NULL DEFAULT 'kharif',
      growth_stage TEXT NOT NULL DEFAULT 'seedling',
      expected_harvest_date TEXT,
      actual_harvest_date TEXT,
      soil_condition_summary TEXT,
      previous_crop_name TEXT,
      historical_yield_kg REAL,
      estimated_yield_kg REAL,
      status TEXT NOT NULL DEFAULT 'active',
      notes TEXT,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (plot_id) REFERENCES ${DbTables.farmPlots}(id) ON DELETE CASCADE,
      FOREIGN KEY (crop_id) REFERENCES ${DbTables.crops}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.cropGrowthRecords} (
      id TEXT PRIMARY KEY,
      crop_record_id TEXT NOT NULL,
      growth_stage TEXT NOT NULL,
      plant_condition TEXT,
      health_score REAL,
      height_cm REAL,
      photo_path TEXT,
      observed_at TEXT NOT NULL,
      notes TEXT,
      $_syncColumns,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.cropDiseaseRecords} (
      id TEXT PRIMARY KEY,
      crop_record_id TEXT NOT NULL,
      disease_name TEXT NOT NULL,
      severity TEXT NOT NULL DEFAULT 'moderate',
      confidence_score REAL,
      detection_source TEXT NOT NULL DEFAULT 'manual',
      diagnosis_status TEXT NOT NULL DEFAULT 'farmer_reported',
      affected_area TEXT,
      symptoms TEXT,
      photo_path TEXT,
      recovery_status TEXT NOT NULL DEFAULT 'active',
      follow_up_at TEXT,
      detected_at TEXT NOT NULL,
      $_syncColumns,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.cropTreatmentRecords} (
      id TEXT PRIMARY KEY,
      crop_record_id TEXT NOT NULL,
      disease_record_id TEXT,
      treatment_type TEXT NOT NULL,
      input_name TEXT NOT NULL,
      dosage TEXT,
      applied_at TEXT NOT NULL,
      notes TEXT,
      $_syncColumns,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE CASCADE,
      FOREIGN KEY (disease_record_id) REFERENCES ${DbTables.cropDiseaseRecords}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.harvestRecords} (
      id TEXT PRIMARY KEY,
      crop_record_id TEXT NOT NULL,
      harvested_at TEXT NOT NULL,
      quantity_kg REAL NOT NULL,
      unit_name TEXT NOT NULL DEFAULT 'kg',
      expected_yield_kg REAL,
      marketable_quantity REAL,
      recoverable_waste_kg REAL DEFAULT 0,
      unusable_waste_kg REAL DEFAULT 0,
      quality_grade TEXT,
      waste_kg REAL DEFAULT 0,
      notes TEXT,
      $_syncColumns,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',

    // D. Financial Management (precision-safe integer paise for INR)
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.expenseRecords} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      plot_id TEXT,
      crop_record_id TEXT,
      category TEXT NOT NULL,
      description TEXT NOT NULL,
      amount_paise INTEGER NOT NULL,
      currency_code TEXT NOT NULL DEFAULT 'INR',
      incurred_at TEXT NOT NULL,
      payment_method TEXT,
      notes TEXT,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (plot_id) REFERENCES ${DbTables.farmPlots}(id) ON DELETE SET NULL,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.incomeRecords} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      crop_record_id TEXT,
      source_type TEXT NOT NULL,
      description TEXT NOT NULL,
      quantity_kg REAL,
      amount_paise INTEGER NOT NULL,
      currency_code TEXT NOT NULL DEFAULT 'INR',
      received_at TEXT NOT NULL,
      buyer_name TEXT,
      notes TEXT,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.loanRecords} (
      id TEXT PRIMARY KEY,
      farm_id TEXT,
      lender_name TEXT NOT NULL,
      loan_purpose TEXT NOT NULL,
      principal_paise INTEGER NOT NULL,
      outstanding_paise INTEGER NOT NULL,
      interest_rate_bps INTEGER NOT NULL,
      tenure_months INTEGER NOT NULL,
      disbursed_at TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'active',
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.emiRecords} (
      id TEXT PRIMARY KEY,
      loan_id TEXT NOT NULL,
      installment_number INTEGER NOT NULL,
      amount_paise INTEGER NOT NULL,
      due_at TEXT NOT NULL,
      paid_at TEXT,
      status TEXT NOT NULL DEFAULT 'pending',
      $_syncColumns,
      FOREIGN KEY (loan_id) REFERENCES ${DbTables.loanRecords}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',

    // E. Agricultural Operations
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.farmingTasks} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      plot_id TEXT,
      crop_record_id TEXT,
      title TEXT NOT NULL,
      description TEXT,
      category TEXT NOT NULL DEFAULT 'general',
      priority TEXT NOT NULL DEFAULT 'medium',
      status TEXT NOT NULL DEFAULT 'pending',
      due_at TEXT NOT NULL,
      completed_at TEXT,
      assigned_worker_id TEXT,
      is_agent_suggested INTEGER NOT NULL DEFAULT 0,
      is_archived INTEGER NOT NULL DEFAULT 0,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (plot_id) REFERENCES ${DbTables.farmPlots}(id) ON DELETE SET NULL,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE SET NULL,
      FOREIGN KEY (assigned_worker_id) REFERENCES ${DbTables.users}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.taskSchedules} (
      id TEXT PRIMARY KEY,
      task_id TEXT NOT NULL,
      recurrence_rule TEXT,
      scheduled_for TEXT NOT NULL,
      reminder_minutes_before INTEGER NOT NULL DEFAULT 30,
      $_syncColumns,
      FOREIGN KEY (task_id) REFERENCES ${DbTables.farmingTasks}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.workerAssignments} (
      id TEXT PRIMARY KEY,
      task_id TEXT NOT NULL,
      worker_user_id TEXT NOT NULL,
      wage_paise INTEGER,
      status TEXT NOT NULL DEFAULT 'assigned',
      assigned_at TEXT NOT NULL,
      $_syncColumns,
      FOREIGN KEY (task_id) REFERENCES ${DbTables.farmingTasks}(id) ON DELETE CASCADE,
      FOREIGN KEY (worker_user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.irrigationSchedules} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      plot_id TEXT NOT NULL,
      planned_liters REAL,
      scheduled_at TEXT NOT NULL,
      duration_minutes INTEGER,
      status TEXT NOT NULL DEFAULT 'scheduled',
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (plot_id) REFERENCES ${DbTables.farmPlots}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
  ];

  static final List<String> indexStatements = <String>[
    'CREATE INDEX IF NOT EXISTS idx_user_roles_user_id ON ${DbTables.userRoles}(user_id)',
    'CREATE INDEX IF NOT EXISTS idx_farms_owner_id ON ${DbTables.farms}(owner_id)',
    'CREATE INDEX IF NOT EXISTS idx_farm_plots_farm_id ON ${DbTables.farmPlots}(farm_id)',
    'CREATE INDEX IF NOT EXISTS idx_farm_plots_owner_id ON ${DbTables.farmPlots}(owner_id)',
    'CREATE INDEX IF NOT EXISTS idx_crop_records_farm_id ON ${DbTables.cropRecords}(farm_id)',
    'CREATE INDEX IF NOT EXISTS idx_crop_records_plot_id ON ${DbTables.cropRecords}(plot_id)',
    'CREATE INDEX IF NOT EXISTS idx_crop_records_owner_id ON ${DbTables.cropRecords}(owner_id)',
    'CREATE INDEX IF NOT EXISTS idx_crop_diseases_crop_id ON ${DbTables.cropDiseaseRecords}(crop_record_id)',
    'CREATE INDEX IF NOT EXISTS idx_crop_treatments_crop_id ON ${DbTables.cropTreatmentRecords}(crop_record_id)',
    'CREATE INDEX IF NOT EXISTS idx_expense_records_farm_id ON ${DbTables.expenseRecords}(farm_id)',
    'CREATE INDEX IF NOT EXISTS idx_expense_records_owner_id ON ${DbTables.expenseRecords}(owner_id)',
    'CREATE INDEX IF NOT EXISTS idx_income_records_farm_id ON ${DbTables.incomeRecords}(farm_id)',
    'CREATE INDEX IF NOT EXISTS idx_income_records_owner_id ON ${DbTables.incomeRecords}(owner_id)',
    'CREATE INDEX IF NOT EXISTS idx_farming_tasks_farm_id ON ${DbTables.farmingTasks}(farm_id)',
    'CREATE INDEX IF NOT EXISTS idx_farming_tasks_owner_due ON ${DbTables.farmingTasks}(owner_id, due_at)',
  ];
}
