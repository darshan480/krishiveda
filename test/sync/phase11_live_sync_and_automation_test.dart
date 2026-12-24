import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/contracts/agent_contexts.dart';
import 'package:krishiveda/core/database/database_constants.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/errors/database_exceptions.dart';
import 'package:krishiveda/core/services/mandi_price_provider.dart';
import 'package:krishiveda/core/services/open_meteo_weather_provider.dart';
import 'package:krishiveda/core/services/proactive_monitor_service.dart';
import 'package:krishiveda/core/sync/sync_engine.dart';
import 'package:krishiveda/core/utils/uuid_generator.dart';
import 'package:krishiveda/data/models/crop_model.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/supporting_models.dart';
import 'package:krishiveda/data/models/sync_queue_item.dart';
import 'package:krishiveda/data/models/task_model.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/repositories/sqlite_notification_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_sync_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_weather_cache_repository.dart';
import 'package:krishiveda/features/community/data/community_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../database/test_db_helper.dart';

class _FakeRemoteSyncAdapter implements RemoteSyncAdapter {
  _FakeRemoteSyncAdapter({
    this.conflictTables = const <String>{},
  });

  bool available = true;
  final Set<String> conflictTables;
  bool failOnce = false;
  final List<String> pushedOrder = <String>[];

  @override
  bool get isAvailable => available;

  @override
  Future<RemotePushResult> pushMutation({
    required String table,
    required String entityId,
    required String operationType,
    required Map<String, Object?> payload,
    required String ownerId,
  }) async {
    pushedOrder.add('$table:$entityId');
    if (failOnce) {
      failOnce = false;
      return const RemotePushResult(
        status: RemotePushStatus.failed,
        errorMessage: 'Transient network timeout',
      );
    }
    if (conflictTables.contains(table)) {
      return const RemotePushResult(
        status: RemotePushStatus.conflict,
        errorMessage: 'Server version mismatch',
      );
    }
    return const RemotePushResult(status: RemotePushStatus.synced);
  }
}

void main() {
  test('Schema v5 creates community_posts and community_comments tables',
      () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final Database db = await dbService.database;
    final List<Map<String, Object?>> tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final Set<String> names =
        tables.map((Map<String, Object?> r) => r['name']! as String).toSet();

    expect(DatabaseConstants.schemaVersion, 5);
    expect(names, contains(DbTables.communityPosts));
    expect(names, contains(DbTables.communityComments));
  });

  test(
      'OpenMeteoWeatherProvider parses live JSON, caches to SQLite, and falls back when offline',
      () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final SqliteUserRepository userRepo = SqliteUserRepository(dbService);
    final String ownerId = UuidGenerator.v4();
    await userRepo.createUser(
      UserModel(
        id: ownerId,
        ownerId: ownerId,
        fullName: 'Weather Tester',
        email: 'weather@krishiveda.test',
      ),
    );
    final String farmId = UuidGenerator.v4();
    final Database db = await dbService.database;
    final Farm farm = Farm(
      id: farmId,
      ownerId: ownerId,
      name: 'Nashik Plot',
      locationName: 'Nashik, MH',
      totalArea: 2.0,
      areaUnit: 'acre',
      latitude: 19.9975,
      longitude: 73.7898,
    );
    await db.insert(DbTables.farms, farm.toMap());

    final SqliteWeatherCacheRepository cacheRepo =
        SqliteWeatherCacheRepository(dbService);
    final OpenMeteoWeatherProvider provider = OpenMeteoWeatherProvider(
      cacheRepository: cacheRepo,
    );

    final String sampleJson = jsonEncode(<String, Object?>{
      'current': <String, Object?>{
        'temperature_2m': 28.4,
        'relative_humidity_2m': 68.0,
        'precipitation': 4.5,
      },
      'daily': <String, Object?>{
        'precipitation_sum': <double>[4.5, 12.0, 0.0],
        'temperature_2m_max': <double>[31.0, 29.0, 32.5],
        'temperature_2m_min': <double>[19.0, 18.5, 20.0],
      },
    });

    final WeatherCache parsed = OpenMeteoWeatherProvider.parseOpenMeteoResponse(
      jsonBody: sampleJson,
      locationKey: 'Nashik, MH',
      ownerId: ownerId,
      farmId: farmId,
    );
    expect(parsed.temperatureC, closeTo(28.4, 0.01));
    expect(parsed.humidityPct, closeTo(68.0, 0.01));
    expect(parsed.rainfallMm, closeTo(4.5, 0.01));
    expect(parsed.forecastJson, contains('28.4'));

    // Persist to cache & verify stale fallback detection
    final DateTime oldFetchedAt =
        DateTime.now().toUtc().subtract(const Duration(hours: 8));
    await cacheRepo.saveCache(
      WeatherCache(
        id: UuidGenerator.v4(),
        ownerId: ownerId,
        farmId: farmId,
        locationKey: 'Nashik, MH',
        temperatureC: 26.0,
        humidityPct: 72.0,
        rainfallMm: 14.0,
        forecastJson: '{"summary":"Cached rain forecast"}',
        fetchedAt: oldFetchedAt,
        expiresAt: oldFetchedAt.add(const Duration(hours: 6)),
      ),
    );

    final WeatherContext? cached = await provider.fetchLatest(
      locationKey: 'Nashik, MH',
      ownerId: ownerId,
      farmId: farmId,
    );
    expect(cached, isNotNull);
    expect(cached!.isStale, isTrue);
    expect(cached.rainfallMm, closeTo(14.0, 0.01));
  });

  test('DataGovMandiPriceProvider returns requiresApiKey when unconfigured',
      () async {
    const DataGovMandiPriceProvider provider =
        DataGovMandiPriceProvider(apiKey: '');
    expect(provider.isConfigured, isFalse);
    final MandiFetchResult res = await provider.fetchPrices(commodity: 'Onion');
    expect(res.success, isFalse);
    expect(res.requiresApiKey, isTrue);
    expect(res.prices, isEmpty);
  });

  test(
      'SyncEngine enforces dependency order, owner isolation, conflict detection, and retries',
      () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final SqliteSyncRepository syncRepo = SqliteSyncRepository(dbService);
    final _FakeRemoteSyncAdapter remote = _FakeRemoteSyncAdapter(
      conflictTables: <String>{DbTables.expenseRecords},
    );
    final SyncEngine engine = SyncEngine(
      syncRepository: syncRepo,
      remoteAdapter: remote,
    );

    final String ownerA = UuidGenerator.v4();
    final String ownerB = UuidGenerator.v4();

    // Enqueue out-of-order for ownerA + one item for ownerB
    await syncRepo.enqueue(
      SyncQueueItem(
        ownerId: ownerA,
        entityType: DbTables.cropRecords,
        entityId: 'crop-1',
        operationType: SyncOperationType.create,
      ),
    );
    await syncRepo.enqueue(
      SyncQueueItem(
        ownerId: ownerA,
        entityType: DbTables.farms,
        entityId: 'farm-1',
        operationType: SyncOperationType.create,
      ),
    );
    await syncRepo.enqueue(
      SyncQueueItem(
        ownerId: ownerA,
        entityType: DbTables.expenseRecords,
        entityId: 'exp-1',
        operationType: SyncOperationType.update,
      ),
    );
    await syncRepo.enqueue(
      SyncQueueItem(
        ownerId: ownerB,
        entityType: DbTables.farms,
        entityId: 'farm-b',
        operationType: SyncOperationType.create,
      ),
    );

    final SyncStatusSnapshot snap = await engine.synchronizeNow(ownerA);
    expect(snap.pendingCount, 0);
    expect(snap.conflictCount, 1);
    // Farms must push before crop_records
    expect(
      remote.pushedOrder.indexOf('${DbTables.farms}:farm-1'),
      lessThan(remote.pushedOrder.indexOf('${DbTables.cropRecords}:crop-1')),
    );
    // Owner B's item must NOT be touched by Owner A's sync
    expect(remote.pushedOrder, isNot(contains('${DbTables.farms}:farm-b')));
    final List<SyncQueueItem> ownerBPending =
        await syncRepo.listPending(ownerId: ownerB);
    expect(ownerBPending.length, 1);

    // Retry failed flow
    remote.failOnce = true;
    await syncRepo.enqueue(
      SyncQueueItem(
        ownerId: ownerA,
        entityType: DbTables.farmingTasks,
        entityId: 'task-1',
        operationType: SyncOperationType.create,
      ),
    );
    final SyncStatusSnapshot failedSnap = await engine.synchronizeNow(ownerA);
    expect(failedSnap.failedCount, 1);
    final SyncStatusSnapshot retriedSnap = await engine.retryFailed(ownerA);
    expect(retriedSnap.failedCount, 0);
    expect(retriedSnap.pendingCount, 0);
  });

  test(
      'ProactiveMonitorService creates deduplicated notifications for overdue tasks, approaching harvests, and rainfall',
      () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final SqliteUserRepository userRepo = SqliteUserRepository(dbService);
    final String ownerId = UuidGenerator.v4();
    await userRepo.createUser(
      UserModel(
        id: ownerId,
        ownerId: ownerId,
        fullName: 'Proactive Farmer',
        email: 'proactive@krishiveda.test',
      ),
    );

    final SqliteNotificationRepository notifRepo =
        SqliteNotificationRepository(dbService);
    final ProactiveMonitorService monitor = ProactiveMonitorService(
      notificationRepository: notifRepo,
    );

    final String farmId = UuidGenerator.v4();
    final DateTime now = DateTime.now().toUtc();
    final List<FarmingTask> tasks = <FarmingTask>[
      FarmingTask(
        ownerId: ownerId,
        farmId: farmId,
        title: 'Apply Bio-fertilizer',
        dueAt: now.subtract(const Duration(hours: 5)),
        status: TaskStatus.pending,
      ),
    ];
    final List<CropRecord> crops = <CropRecord>[
      CropRecord(
        ownerId: ownerId,
        farmId: farmId,
        plotId: UuidGenerator.v4(),
        cropName: 'Tomato',
        sowingDate: now.subtract(const Duration(days: 65)),
        expectedHarvestDate: now.add(const Duration(days: 3)),
        status: 'active',
      ),
    ];
    final WeatherCache heavyRain = WeatherCache(
      id: UuidGenerator.v4(),
      ownerId: ownerId,
      farmId: farmId,
      locationKey: 'Pune, MH',
      temperatureC: 24.0,
      humidityPct: 85.0,
      rainfallMm: 18.5,
      forecastJson: '{"summary":"Heavy rain expected"}',
      fetchedAt: now,
      expiresAt: now.add(const Duration(hours: 6)),
    );

    final int firstCount = await monitor.evaluateAndNotify(
      ownerId: ownerId,
      tasks: tasks,
      crops: crops,
      latestWeather: heavyRain,
    );
    expect(firstCount, 3);

    // Second run with same state must deduplicate and emit 0 new notifications
    final int secondCount = await monitor.evaluateAndNotify(
      ownerId: ownerId,
      tasks: tasks,
      crops: crops,
      latestWeather: heavyRain,
    );
    expect(secondCount, 0);

    final List<NotificationRecord> unread =
        await notifRepo.listUnreadForUser(ownerId);
    expect(unread.length, 3);
  });

  test(
      'SqliteCommunityRepository supports CRUD, comments, reporting, and owner isolation',
      () async {
    final SqliteDatabaseService dbService = await openInMemoryTestDb();
    addTearDown(dbService.close);

    final SqliteUserRepository userRepo = SqliteUserRepository(dbService);
    final String ownerA = UuidGenerator.v4();
    final String ownerB = UuidGenerator.v4();
    await userRepo.createUser(
      UserModel(
        id: ownerA,
        ownerId: ownerA,
        fullName: 'Farmer A',
        email: 'a@krishiveda.test',
      ),
    );
    await userRepo.createUser(
      UserModel(
        id: ownerB,
        ownerId: ownerB,
        fullName: 'Farmer B',
        email: 'b@krishiveda.test',
      ),
    );

    final SqliteCommunityRepository repo = SqliteCommunityRepository(dbService);
    final CommunityPost created = await repo.createPost(
      CommunityPost(
        ownerId: ownerA,
        authorName: 'Farmer A',
        category: 'waste_to_wealth',
        title: 'Sugarcane trash mulching',
        body: 'Looking for composting tips after harvest.',
      ),
    );

    final List<CommunityPost> postsA = await repo.listPosts(ownerId: ownerA);
    expect(postsA.length, 1);
    expect(postsA.first.title, 'Sugarcane trash mulching');

    // Owner B cannot see or report Owner A's local draft post
    final List<CommunityPost> postsB = await repo.listPosts(ownerId: ownerB);
    expect(postsB, isEmpty);
    await expectLater(
      repo.reportPost(created.id, ownerId: ownerB),
      throwsA(isA<AppDatabaseException>()),
    );

    final CommunityComment comment = await repo.addComment(
      CommunityComment(
        ownerId: ownerA,
        postId: created.id,
        authorName: 'Farmer A',
        body: 'Use Trichoderma for faster decomposition.',
      ),
    );
    expect(comment.postId, created.id);

    final List<CommunityComment> comments =
        await repo.listCommentsForPost(created.id, ownerId: ownerA);
    expect(comments.length, 1);

    final CommunityPost reported =
        await repo.reportPost(created.id, ownerId: ownerA);
    expect(reported.isReported, isTrue);

    await repo.deletePost(created.id, ownerId: ownerA);
    final List<CommunityPost> afterDelete =
        await repo.listPosts(ownerId: ownerA);
    expect(afterDelete, isEmpty);
  });

  test(
      'SupabaseRemoteSyncAdapter.sanitizeCloudPayload strips SQLite-only columns and skips local-only tables',
      () {
    final Map<String, Object?>? sanitizedFarm =
        SupabaseRemoteSyncAdapter.sanitizeCloudPayload(
      DbTables.farms,
      <String, Object?>{
        'id': 'farm-uuid',
        'owner_id': 'user-uuid',
        'name': 'Green Valley',
        'location_name': 'Pune',
        'total_area': 3.5,
        'sync_status': 'pending',
        'last_synced_at': null,
        'photo_path': '/local/farm.jpg',
        'notes': 'Local note',
      },
    );
    expect(sanitizedFarm, isNotNull);
    expect(sanitizedFarm!['name'], 'Green Valley');
    expect(sanitizedFarm.containsKey('sync_status'), isFalse);
    expect(sanitizedFarm.containsKey('last_synced_at'), isFalse);
    expect(sanitizedFarm.containsKey('photo_path'), isFalse);
    expect(sanitizedFarm.containsKey('notes'), isFalse);

    final Map<String, Object?>? localOnly =
        SupabaseRemoteSyncAdapter.sanitizeCloudPayload(
      DbTables.soilProfiles,
      <String, Object?>{'id': 'soil-1'},
    );
    expect(localOnly, isNull);
  });
}
