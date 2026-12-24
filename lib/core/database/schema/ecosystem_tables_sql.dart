import '../database_constants.dart';

/// DDL statements for ecosystem, AI agent, and supporting tables:
/// F. Marketplace
/// G. AI Agent Infrastructure
/// H. Supporting Models (notifications, caches, schemes, sustainability, sync)
abstract final class EcosystemTablesSql {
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
    // F. Marketplace
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.produceListings} (
      id TEXT PRIMARY KEY,
      farm_id TEXT,
      crop_name TEXT NOT NULL,
      variety TEXT,
      quantity_kg REAL NOT NULL,
      unit_name TEXT NOT NULL DEFAULT 'kg',
      price_per_kg_paise INTEGER NOT NULL,
      quality_grade TEXT,
      location_name TEXT,
      harvest_date TEXT,
      available_from TEXT,
      description TEXT,
      photo_path TEXT,
      status TEXT NOT NULL DEFAULT 'draft',
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.wasteListings} (
      id TEXT PRIMARY KEY,
      farm_id TEXT,
      crop_record_id TEXT,
      title TEXT,
      waste_type TEXT NOT NULL,
      reuse_pathway TEXT NOT NULL,
      quantity_kg REAL NOT NULL,
      unit_name TEXT NOT NULL DEFAULT 'kg',
      recoverable_quantity REAL,
      waste_condition TEXT,
      contamination_status TEXT NOT NULL DEFAULT 'unknown',
      price_paise INTEGER NOT NULL DEFAULT 0,
      location_name TEXT,
      available_from TEXT,
      description TEXT,
      photo_path TEXT,
      status TEXT NOT NULL DEFAULT 'draft',
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.buyerRequirements} (
      id TEXT PRIMARY KEY,
      commodity_name TEXT NOT NULL,
      quantity_kg REAL NOT NULL,
      max_price_per_kg_paise INTEGER,
      location_name TEXT,
      is_waste_requirement INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'open',
      $_syncColumns,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.equipmentListings} (
      id TEXT PRIMARY KEY,
      equipment_name TEXT NOT NULL,
      category TEXT NOT NULL,
      hourly_rate_paise INTEGER NOT NULL,
      location_name TEXT,
      is_available INTEGER NOT NULL DEFAULT 1,
      $_syncColumns,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.coldStorageListings} (
      id TEXT PRIMARY KEY,
      facility_name TEXT NOT NULL,
      available_capacity_tons REAL NOT NULL,
      rate_per_quintal_day_paise INTEGER NOT NULL,
      location_name TEXT NOT NULL,
      temperature_range_c TEXT,
      $_syncColumns,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.marketplaceRequests} (
      id TEXT PRIMARY KEY,
      listing_type TEXT NOT NULL,
      listing_id TEXT NOT NULL,
      requester_id TEXT NOT NULL,
      offered_amount_paise INTEGER,
      quantity_kg REAL,
      requires_user_approval INTEGER NOT NULL DEFAULT 1,
      status TEXT NOT NULL DEFAULT 'pending',
      $_syncColumns,
      FOREIGN KEY (requester_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',

    // G. AI Agent Infrastructure
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.agentActivities} (
      id TEXT PRIMARY KEY,
      agent_id TEXT NOT NULL,
      trigger_type TEXT NOT NULL,
      farm_id TEXT,
      crop_record_id TEXT,
      recommendation TEXT NOT NULL,
      decision_summary TEXT NOT NULL,
      action_status TEXT NOT NULL DEFAULT 'logged',
      requires_user_approval INTEGER NOT NULL DEFAULT 0,
      executed_at TEXT NOT NULL,
      error_message TEXT,
      is_offline_generated INTEGER NOT NULL DEFAULT 1,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE SET NULL,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.agentRecommendations} (
      id TEXT PRIMARY KEY,
      agent_id TEXT NOT NULL,
      trigger_type TEXT NOT NULL,
      farm_id TEXT,
      crop_record_id TEXT,
      title TEXT NOT NULL,
      recommendation TEXT NOT NULL,
      decision_summary TEXT NOT NULL,
      confidence_score REAL,
      disclaimer TEXT,
      requires_user_approval INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'pending_review',
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE SET NULL,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.agentActions} (
      id TEXT PRIMARY KEY,
      recommendation_id TEXT NOT NULL,
      agent_id TEXT NOT NULL,
      action_type TEXT NOT NULL,
      payload_json TEXT,
      requires_user_approval INTEGER NOT NULL DEFAULT 1,
      action_status TEXT NOT NULL DEFAULT 'awaiting_approval',
      executed_at TEXT,
      error_message TEXT,
      $_syncColumns,
      FOREIGN KEY (recommendation_id) REFERENCES ${DbTables.agentRecommendations}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.agentExecutionLogs} (
      id TEXT PRIMARY KEY,
      agent_id TEXT NOT NULL,
      action_id TEXT,
      activity_id TEXT,
      log_level TEXT NOT NULL DEFAULT 'info',
      message TEXT NOT NULL,
      error_details TEXT,
      logged_at TEXT NOT NULL,
      owner_id TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (action_id) REFERENCES ${DbTables.agentActions}(id) ON DELETE SET NULL,
      FOREIGN KEY (activity_id) REFERENCES ${DbTables.agentActivities}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',

    // H. Supporting Models
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.notificationRecords} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'general',
      is_read INTEGER NOT NULL DEFAULT 0,
      is_voice_alert INTEGER NOT NULL DEFAULT 0,
      scheduled_at TEXT,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.weatherCache} (
      id TEXT PRIMARY KEY,
      farm_id TEXT,
      location_key TEXT NOT NULL,
      temperature_c REAL,
      humidity_pct REAL,
      rainfall_mm REAL,
      forecast_json TEXT NOT NULL,
      fetched_at TEXT NOT NULL,
      expires_at TEXT NOT NULL,
      is_demo_data INTEGER NOT NULL DEFAULT 0,
      owner_id TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.mandiPriceCache} (
      id TEXT PRIMARY KEY,
      commodity TEXT NOT NULL,
      variety TEXT,
      grade TEXT,
      market_name TEXT NOT NULL,
      district TEXT,
      state TEXT,
      min_price_paise INTEGER NOT NULL,
      max_price_paise INTEGER NOT NULL,
      modal_price_paise INTEGER NOT NULL,
      unit_name TEXT NOT NULL DEFAULT 'quintal',
      reported_date TEXT,
      fetched_at TEXT NOT NULL,
      expires_at TEXT NOT NULL,
      is_demo_data INTEGER NOT NULL DEFAULT 0,
      source_label TEXT NOT NULL DEFAULT 'agmarknet_api',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.mandiPriceAlerts} (
      id TEXT PRIMARY KEY,
      owner_id TEXT NOT NULL,
      commodity TEXT NOT NULL,
      market_name TEXT,
      target_price_paise INTEGER,
      change_threshold_pct REAL,
      is_active INTEGER NOT NULL DEFAULT 1,
      last_triggered_at TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.youtubeVideoCache} (
      id TEXT PRIMARY KEY,
      video_id TEXT NOT NULL UNIQUE,
      title TEXT NOT NULL,
      description TEXT NOT NULL,
      thumbnail_url TEXT NOT NULL,
      channel_name TEXT NOT NULL,
      published_at TEXT NOT NULL,
      video_url TEXT NOT NULL,
      duration TEXT,
      language_code TEXT NOT NULL DEFAULT 'en',
      query_tag TEXT NOT NULL,
      is_credible_institution INTEGER NOT NULL DEFAULT 0,
      fetched_at TEXT NOT NULL,
      expires_at TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.governmentSchemes} (
      id TEXT PRIMARY KEY,
      scheme_code TEXT NOT NULL UNIQUE,
      title TEXT NOT NULL,
      department TEXT,
      central_or_state TEXT NOT NULL DEFAULT 'central',
      applicable_states TEXT,
      summary TEXT NOT NULL,
      eligibility_criteria TEXT,
      benefit_summary TEXT,
      required_documents TEXT,
      application_process TEXT,
      application_start_date TEXT,
      application_deadline TEXT,
      official_application_url TEXT,
      source_url TEXT,
      publication_date TEXT,
      last_verified_date TEXT,
      state_scope TEXT NOT NULL DEFAULT 'central',
      fetched_at TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.insuranceRecords} (
      id TEXT PRIMARY KEY,
      farm_id TEXT,
      crop_record_id TEXT,
      policy_number TEXT,
      provider_name TEXT NOT NULL,
      premium_paise INTEGER NOT NULL,
      sum_insured_paise INTEGER NOT NULL,
      valid_until TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'active',
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE SET NULL,
      FOREIGN KEY (crop_record_id) REFERENCES ${DbTables.cropRecords}(id) ON DELETE SET NULL,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.sustainabilityRecords} (
      id TEXT PRIMARY KEY,
      farm_id TEXT NOT NULL,
      water_saved_liters REAL DEFAULT 0,
      waste_recycled_kg REAL DEFAULT 0,
      estimated_co2_offset_kg REAL DEFAULT 0,
      recorded_at TEXT NOT NULL,
      $_syncColumns,
      FOREIGN KEY (farm_id) REFERENCES ${DbTables.farms}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.syncQueueItems} (
      id TEXT PRIMARY KEY,
      owner_id TEXT NOT NULL,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      operation_type TEXT NOT NULL,
      payload_json TEXT,
      status TEXT NOT NULL DEFAULT 'pending',
      retry_count INTEGER NOT NULL DEFAULT 0,
      last_error TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.userPreferences} (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      preferred_locale TEXT NOT NULL DEFAULT 'en',
      theme_mode TEXT NOT NULL DEFAULT 'system',
      active_role_id TEXT,
      notifications_enabled INTEGER NOT NULL DEFAULT 1,
      voice_alerts_enabled INTEGER NOT NULL DEFAULT 1,
      offline_mode_only INTEGER NOT NULL DEFAULT 0,
      $_syncColumns,
      FOREIGN KEY (user_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.communityPosts} (
      id TEXT PRIMARY KEY,
      author_name TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'general',
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      is_reported INTEGER NOT NULL DEFAULT 0,
      $_syncColumns,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.communityComments} (
      id TEXT PRIMARY KEY,
      post_id TEXT NOT NULL,
      author_name TEXT NOT NULL,
      body TEXT NOT NULL,
      $_syncColumns,
      FOREIGN KEY (post_id) REFERENCES ${DbTables.communityPosts}(id) ON DELETE CASCADE,
      FOREIGN KEY (owner_id) REFERENCES ${DbTables.users}(id) ON DELETE CASCADE
    )
    ''',
  ];

  static final List<String> indexStatements = <String>[
    'CREATE INDEX IF NOT EXISTS idx_produce_listings_owner ON ${DbTables.produceListings}(owner_id)',
    'CREATE INDEX IF NOT EXISTS idx_waste_listings_owner ON ${DbTables.wasteListings}(owner_id)',
    'CREATE INDEX IF NOT EXISTS idx_agent_activities_owner_time ON ${DbTables.agentActivities}(owner_id, executed_at)',
    'CREATE INDEX IF NOT EXISTS idx_agent_activities_farm_id ON ${DbTables.agentActivities}(farm_id)',
    'CREATE INDEX IF NOT EXISTS idx_agent_recs_farm_id ON ${DbTables.agentRecommendations}(farm_id)',
    'CREATE INDEX IF NOT EXISTS idx_agent_actions_rec_id ON ${DbTables.agentActions}(recommendation_id)',
    'CREATE INDEX IF NOT EXISTS idx_notifications_user_read ON ${DbTables.notificationRecords}(user_id, is_read)',
    'CREATE INDEX IF NOT EXISTS idx_weather_cache_farm_expires ON ${DbTables.weatherCache}(farm_id, expires_at)',
    'CREATE INDEX IF NOT EXISTS idx_mandi_cache_commodity ON ${DbTables.mandiPriceCache}(commodity, fetched_at)',
    'CREATE INDEX IF NOT EXISTS idx_sync_queue_status_created ON ${DbTables.syncQueueItems}(status, created_at)',
    'CREATE INDEX IF NOT EXISTS idx_sync_queue_entity ON ${DbTables.syncQueueItems}(entity_type, entity_id)',
  ];
}
