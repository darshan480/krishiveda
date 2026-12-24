import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/agents/orchestrator/tool_registry.dart';
import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:krishiveda/core/services/government_scheme_service.dart';
import 'package:krishiveda/core/services/mandi_csv_parser.dart';
import 'package:krishiveda/core/services/mandi_price_provider.dart';
import 'package:krishiveda/core/services/youtube_video_service.dart';
import 'package:krishiveda/data/models/farm_model.dart';
import 'package:krishiveda/data/models/service_models.dart';
import 'package:krishiveda/data/models/user_model.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_activity_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_agent_audit_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_crop_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_farm_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_finance_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_notification_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_services_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_task_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_user_repository.dart';
import 'package:krishiveda/data/repositories/sqlite_weather_cache_repository.dart';
import 'package:krishiveda/features/home/presentation/widgets/home_mandi_ticker.dart';

import '../database/test_db_helper.dart';

void main() {

  late SqliteDatabaseService dbService;
  late SqliteServicesRepository servicesRepo;
  late SqliteNotificationRepository notifRepo;
  late SqliteUserRepository userRepo;

  const String ownerId = '11111111-1111-4111-8111-111111111111';

  setUp(() async {
    dbService = await openInMemoryTestDb();
    servicesRepo = SqliteServicesRepository(dbService);
    notifRepo = SqliteNotificationRepository(dbService);
    userRepo = SqliteUserRepository(dbService);
    await userRepo.createUser(
      UserModel(
        id: ownerId,
        email: 'farmer@example.com',
        fullName: 'Ramesh Patil',
        state: 'Maharashtra',
        district: 'Nashik',
      ),
    );
  });

  tearDown(() async {
    await dbService.close();
  });

  test('Mandi history change % only computes for exact commodity/market/variety/grade/unit', () async {
    final DateTime t1 = DateTime.utc(2026, 12, 20);
    final DateTime t2 = DateTime.utc(2026, 12, 24);

    final MandiPriceCache oldRec = MandiPriceCache(
      id: 'm1',
      commodity: 'Tomato',
      variety: 'Hybrid',
      grade: 'FAQ',
      marketName: 'Nashik',
      state: 'Maharashtra',
      minPricePaise: 150000,
      maxPricePaise: 220000,
      modalPricePaise: 200000,
      reportedDate: '20/12/2026',
      fetchedAt: t1,
      expiresAt: t1.add(const Duration(hours: 12)),
    );
    final MandiPriceCache diffVariety = MandiPriceCache(
      id: 'm2',
      commodity: 'Tomato',
      variety: 'Desi',
      grade: 'FAQ',
      marketName: 'Nashik',
      state: 'Maharashtra',
      minPricePaise: 160000,
      maxPricePaise: 230000,
      modalPricePaise: 210000,
      reportedDate: '22/12/2026',
      fetchedAt: t1.add(const Duration(days: 2)),
      expiresAt: t2,
    );
    final MandiPriceCache newRec = MandiPriceCache(
      id: 'm3',
      commodity: 'Tomato',
      variety: 'Hybrid',
      grade: 'FAQ',
      marketName: 'Nashik',
      state: 'Maharashtra',
      minPricePaise: 180000,
      maxPricePaise: 250000,
      modalPricePaise: 220000,
      reportedDate: '24/12/2026',
      fetchedAt: t2,
      expiresAt: t2.add(const Duration(hours: 12)),
    );

    await servicesRepo.upsertMandiPrices(<MandiPriceCache>[oldRec, diffVariety, newRec]);
    final List<MandiPriceCache> hist =
        await servicesRepo.listHistoricalMandiPrices(commodity: 'Tomato');

    final double? pct = servicesRepo.computeMandiPriceChangePct(newRec, hist);
    expect(pct, isNotNull);
    expect(pct!, closeTo(10.0, 0.01));

    // No comparable prior record for diffVariety -> null (never invented)
    expect(servicesRepo.computeMandiPriceChangePct(diffVariety, hist), isNull);
  });

  test('Mandi price alerts trigger deduplicated notifications', () async {
    await servicesRepo.createMandiPriceAlert(
      MandiPriceAlert(
        ownerId: ownerId,
        commodity: 'Onion',
        marketName: 'Lasalgaon',
        targetPricePaise: 240000,
      ),
    );
    final DataGovMandiPriceProvider provider = DataGovMandiPriceProvider(
      servicesRepository: servicesRepo,
      notificationRepository: notifRepo,
    );
    final List<MandiPriceCache> latest = <MandiPriceCache>[
      MandiPriceCache(
        commodity: 'Onion',
        marketName: 'Lasalgaon',
        minPricePaise: 200000,
        maxPricePaise: 270000,
        modalPricePaise: 250000,
        reportedDate: '24/12/2026',
        fetchedAt: DateTime.now().toUtc(),
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 12)),
      ),
    ];

    final int first = await provider.evaluatePriceAlerts(
      ownerId: ownerId,
      latestPrices: latest,
    );
    final int second = await provider.evaluatePriceAlerts(
      ownerId: ownerId,
      latestPrices: latest,
    );
    expect(first, 1);
    expect(second, 0);
  });

  test('GovernmentSchemeService classifies eligibility accurately without guaranteeing approval', () {
    final GovernmentSchemeService svc = GovernmentSchemeService(
      servicesRepository: servicesRepo,
    );
    final GovernmentScheme mahadbt = GovernmentScheme(
      schemeCode: 'MAHADBT-AGRI',
      title: 'MahaDBT Agriculture',
      summary: 'Maharashtra micro-irrigation subsidy',
      centralOrState: 'state',
      applicableStates: 'Maharashtra',
      fetchedAt: DateTime.now().toUtc(),
    );
    final Farm mhFarm = Farm(
      ownerId: ownerId,
      name: 'Patil Farm',
      state: 'Maharashtra',
      district: 'Nashik',
      locationName: 'Niphad',
      totalArea: 3.0,
      areaUnit: 'acre',
    );
    final Farm gjFarm = Farm(
      ownerId: ownerId,
      name: 'Gujarat Farm',
      state: 'Gujarat',
      district: 'Anand',
      locationName: 'Anand',
      totalArea: 3.0,
      areaUnit: 'acre',
    );

    expect(
      svc.evaluateEligibility(scheme: mahadbt, farms: <Farm>[mhFarm]),
      SchemeEligibilityStatus.potentiallyEligible,
    );
    expect(
      svc.evaluateEligibility(scheme: mahadbt, farms: <Farm>[gjFarm]),
      SchemeEligibilityStatus.potentiallyNotEligible,
    );
    expect(
      svc.evaluateEligibility(scheme: mahadbt, farms: const <Farm>[]),
      SchemeEligibilityStatus.insufficientInformation,
    );
  });

  test('YouTube video metadata cache and all 12 new AI tools are registered', () async {
    final DateTime now = DateTime.now().toUtc();
    await servicesRepo.upsertYoutubeVideos(<YoutubeVideoItem>[
      YoutubeVideoItem(
        videoId: 'abc123',
        title: 'ICAR Drip Irrigation Guide',
        description: 'Official KVK guide',
        thumbnailUrl: 'https://i.ytimg.com/vi/abc123/hqdefault.jpg',
        channelName: 'ICAR Krishi',
        publishedAt: '2026-12-01T00:00:00Z',
        videoUrl: 'https://www.youtube.com/watch?v=abc123',
        queryTag: 'irrigation',
        isCredibleInstitution: true,
        fetchedAt: now,
        expiresAt: now.add(const Duration(hours: 24)),
      ),
    ]);
    final List<YoutubeVideoItem> cached =
        await servicesRepo.listCachedYoutubeVideos(queryTag: 'irrigation');
    expect(cached.length, 1);
    expect(cached.first.isCredibleInstitution, isTrue);

    final ToolRegistry registry = createDefaultToolRegistry(
      farmRepository: SqliteFarmRepository(dbService),
      plotRepository: SqlitePlotRepository(dbService),
      cropRepository: SqliteCropRepository(dbService),
      taskRepository: SqliteTaskRepository(dbService),
      financeRepository: SqliteFinanceRepository(dbService),
      agentActivityRepository: SqliteAgentActivityRepository(dbService),
      agentAuditRepository: SqliteAgentAuditRepository(dbService),
      notificationRepository: notifRepo,
      weatherCacheRepository: SqliteWeatherCacheRepository(dbService),
      servicesRepository: servicesRepo,
    );

    for (final String toolName in <String>[
      'get_mandi_prices',
      'compare_mandi_prices',
      'get_price_history',
      'get_relevant_markets',
      'create_price_alert',
      'search_farming_videos',
      'recommend_learning_content',
      'search_government_schemes',
      'get_scheme_details',
      'check_scheme_eligibility',
      'get_scheme_updates',
      'get_scheme_application_requirements',
    ]) {
      expect(registry.find(toolName), isNotNull, reason: 'Missing $toolName');
    }
  });

  testWidgets('HomeMandiTicker renders cached items and supports pause toggle', (WidgetTester tester) async {
    final DateTime now = DateTime.now().toUtc();
    final List<MandiPriceCache> items = <MandiPriceCache>[
      MandiPriceCache(
        commodity: 'Tomato',
        marketName: 'Nashik',
        minPricePaise: 150000,
        maxPricePaise: 210000,
        modalPricePaise: 190000,
        reportedDate: '24/12/2026',
        fetchedAt: now,
        expiresAt: now.add(const Duration(hours: 12)),
      ),
      MandiPriceCache(
        commodity: 'Onion',
        marketName: 'Lasalgaon',
        minPricePaise: 200000,
        maxPricePaise: 260000,
        modalPricePaise: 240000,
        reportedDate: '24/12/2026',
        fetchedAt: now,
        expiresAt: now.add(const Duration(hours: 12)),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeMandiTicker(
            servicesRepository: servicesRepo,
            initialItems: items,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Mandi Prices (AGMARKNET)'), findsOneWidget);
    expect(find.text('Tomato'), findsOneWidget);
    expect(find.text('View All'), findsOneWidget);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    // Unmount widget cleanly before tearDown closes SQLite.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('MandiCsvParser parses official Data.gov.in CSV and prevents duplicates on upsert', () async {
    const String sampleCsv =
        'State,District,Market,Commodity,Variety,Grade,Arrival_Date,Min_x0020_Price,Max_x0020_Price,Modal_x0020_Price\n'
        'Keralam,Kottayam,"Thalayolaparambu Market",Banana,"Banana - Ripe",Medium,24/12/2026,5200,5500,5300\n'
        'Punjab,Amritsar,"Rayya APMC",Peas Wet,Other,FAQ,24/12/2026,2300,2500,2410\n';

    final List<MandiPriceCache> parsed = MandiCsvParser.parse(sampleCsv);
    expect(parsed.length, 2);
    expect(parsed.first.commodity, 'Banana');
    expect(parsed.first.marketName, 'Thalayolaparambu Market');
    expect(parsed.first.modalPricePaise, 530000);
    expect(parsed.first.reportedDate, '24/12/2026');
    expect(parsed.first.isManualImport, isTrue);
    expect(parsed.first.isStaleAt(DateTime.now().toUtc()), isTrue);

    await servicesRepo.upsertMandiPrices(parsed);
    await servicesRepo.upsertMandiPrices(MandiCsvParser.parse(sampleCsv));
    final List<MandiPriceCache> stored =
        await servicesRepo.listCachedMandiPrices(query: 'Banana');
    expect(stored.length, 1);
  });

  test('YoutubeVideoService provides official channels, search URL fallback, and duplicate prevention', () async {
    expect(YoutubeVideoService.officialChannels.length, greaterThanOrEqualTo(4));
    final String url = YoutubeVideoService.buildYoutubeSearchUrl('tomato blight');
    expect(url, startsWith('https://www.youtube.com/results?search_query='));

    final DateTime now = DateTime.now().toUtc();
    final YoutubeVideoItem item = YoutubeVideoItem(
      videoId: 'Sbc6mzPCdtY',
      title: 'Kisan Diwas Live',
      description: 'DD Kisan',
      thumbnailUrl: 'https://i.ytimg.com/vi/Sbc6mzPCdtY/hqdefault.jpg',
      channelName: 'DD Kisan',
      publishedAt: '2026-12-23T00:00:00Z',
      videoUrl: 'https://www.youtube.com/watch?v=Sbc6mzPCdtY',
      languageCode: 'hi',
      queryTag: 'kisan',
      isCredibleInstitution: true,
      fetchedAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
    );
    await servicesRepo.upsertYoutubeVideos(<YoutubeVideoItem>[item, item]);
    final List<YoutubeVideoItem> rows =
        await servicesRepo.listCachedYoutubeVideos(queryTag: 'kisan');
    expect(rows.length, 1);
  });
}
