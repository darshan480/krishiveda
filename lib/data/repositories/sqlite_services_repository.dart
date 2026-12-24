import 'package:sqflite/sqflite.dart';

import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/service_models.dart';
import 'sqlite_base_repository.dart';

/// Snapshot of real locally recorded sustainability metrics (no invented CO2).
class SustainabilityMetricsSnapshot {
  const SustainabilityMetricsSnapshot({
    required this.totalHarvestWasteKg,
    required this.recoverableWasteKg,
    required this.completedRecycledOrSoldWasteKg,
    required this.pendingDraftWasteKg,
    required this.recordedWasteIncomePaise,
    required this.equipmentListingsCount,
  });

  final double totalHarvestWasteKg;
  final double recoverableWasteKg;
  final double completedRecycledOrSoldWasteKg;
  final double pendingDraftWasteKg;
  final int recordedWasteIncomePaise;
  final int equipmentListingsCount;
}

/// SQLite repository for Loans, Insurance, Schemes, Mandi Cache, and
/// Sustainability metrics.
class SqliteServicesRepository extends SqliteBaseRepository {
  const SqliteServicesRepository(super.databaseService);

  // --- Loans ---

  Future<LoanRecord> createLoan(LoanRecord loan) async {
    await insertWithSync(table: DbTables.loanRecords, entity: loan);
    return loan;
  }

  Future<List<LoanRecord>> listLoansByOwner(String ownerId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.loanRecords,
      ownerId: ownerId,
      orderBy: 'disbursed_at DESC',
    );
    return rows.map(LoanRecord.fromMap).toList();
  }

  Future<LoanRecord> recordLoanPayment({
    required String loanId,
    required String ownerId,
    required int paymentPaise,
  }) async {
    if (paymentPaise <= 0) {
      throw const ValidationException(
        'Payment amount must be positive.',
        field: 'paymentPaise',
      );
    }
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.loanRecords,
      id: loanId,
      ownerId: ownerId,
    );
    if (row == null) {
      throw AppDatabaseException('Loan $loanId not found for owner $ownerId.');
    }
    final LoanRecord existing = LoanRecord.fromMap(row);
    final int currentOut = existing.outstandingPaise ?? existing.principalPaise;
    final int nextOut = (currentOut - paymentPaise).clamp(0, existing.principalPaise);
    final LoanRecord updated = existing.copyWith(
      outstandingPaise: nextOut,
      status: nextOut == 0 ? 'closed' : existing.status,
      version: existing.version + 1,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateWithSync(table: DbTables.loanRecords, entity: updated);
    return updated;
  }

  // --- Insurance ---

  Future<InsuranceRecord> createInsurance(InsuranceRecord record) async {
    await insertWithSync(table: DbTables.insuranceRecords, entity: record);
    return record;
  }

  Future<List<InsuranceRecord>> listInsuranceByOwner(String ownerId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.insuranceRecords,
      ownerId: ownerId,
      orderBy: 'valid_until ASC',
    );
    return rows.map(InsuranceRecord.fromMap).toList();
  }

  // --- Government Schemes (verified official references) ---

  Future<List<GovernmentScheme>> listSchemes() async {
    final Database db = await databaseService.database;
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.governmentSchemes,
      orderBy: 'title ASC',
    );
    if (rows.isNotEmpty) {
      return rows.map(GovernmentScheme.fromMap).toList();
    }

    // Seed verified official reference summaries (with official portal URLs)
    final DateTime verifiedDate = DateTime.utc(2026, 12, 1);
    final List<GovernmentScheme> defaults = <GovernmentScheme>[
      GovernmentScheme(
        schemeCode: 'PM-KISAN',
        title: 'PM-KISAN (Pradhan Mantri Kisan Samman Nidhi)',
        summary:
            'Central sector income support scheme for eligible landholding farmer families. Official source: https://pmkisan.gov.in/',
        eligibilityCriteria:
            'Landholding farmer families subject to exclusion criteria.',
        benefitSummary: 'Financial benefit transferred via DBT (verify current tranche on pmkisan.gov.in).',
        fetchedAt: verifiedDate,
      ),
      GovernmentScheme(
        schemeCode: 'PMFBY',
        title: 'PMFBY (Pradhan Mantri Fasal Bima Yojana)',
        summary:
            'Crop insurance against non-preventable natural risks from pre-sowing to post-harvest. Official source: https://pmfby.gov.in/',
        eligibilityCriteria:
            'Farmers growing notified crops in notified areas during Kharif/Rabi.',
        benefitSummary: 'Subsidized crop insurance coverage for yield loss.',
        fetchedAt: verifiedDate,
      ),
      GovernmentScheme(
        schemeCode: 'KCC',
        title: 'Kisan Credit Card (KCC)',
        summary:
            'Timely short-term credit support for cultivation, post-harvest, and working capital. Official source: https://www.myscheme.gov.in/',
        eligibilityCriteria:
            'Cultivating farmers, tenant farmers, oral lessees, and SHGs.',
        benefitSummary: 'Revolving credit limit through participating banks.',
        fetchedAt: verifiedDate,
      ),
    ];

    for (final GovernmentScheme s in defaults) {
      await db.insert(
        DbTables.governmentSchemes,
        s.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    return defaults;
  }

  Future<void> upsertSchemes(List<GovernmentScheme> schemes) async {
    final Database db = await databaseService.database;
    final Batch batch = db.batch();
    for (final GovernmentScheme s in schemes) {
      batch.insert(
        DbTables.governmentSchemes,
        s.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // --- Mandi Price Cache & Historical Price Intelligence ---

  Future<void> upsertMandiPrices(List<MandiPriceCache> prices) async {
    if (prices.isEmpty) return;
    final Database db = await databaseService.database;
    final Batch batch = db.batch();
    for (final MandiPriceCache p in prices) {
      batch.insert(
        DbTables.mandiPriceCache,
        p.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<MandiPriceCache>> listCachedMandiPrices({
    String? query,
  }) async {
    final Database db = await databaseService.database;
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.mandiPriceCache,
      where: query != null && query.trim().isNotEmpty
          ? '(LOWER(commodity) LIKE ? OR LOWER(market_name) LIKE ? OR LOWER(COALESCE(state, \'\')) LIKE ? OR LOWER(COALESCE(district, \'\')) LIKE ?)'
          : null,
      whereArgs: query != null && query.trim().isNotEmpty
          ? <Object?>[
              '%${query.trim().toLowerCase()}%',
              '%${query.trim().toLowerCase()}%',
              '%${query.trim().toLowerCase()}%',
              '%${query.trim().toLowerCase()}%',
            ]
          : null,
      orderBy: 'fetched_at DESC',
    );
    return rows.map(MandiPriceCache.fromMap).toList();
  }

  Future<List<MandiPriceCache>> listHistoricalMandiPrices({
    required String commodity,
    String? marketName,
    int limit = 30,
  }) async {
    final Database db = await databaseService.database;
    final String whereClause = marketName != null && marketName.trim().isNotEmpty
        ? 'LOWER(commodity) LIKE ? AND LOWER(market_name) LIKE ?'
        : 'LOWER(commodity) LIKE ?';
    final List<Object?> whereArgs = marketName != null && marketName.trim().isNotEmpty
        ? <Object?>[
            '%${commodity.trim().toLowerCase()}%',
            '%${marketName.trim().toLowerCase()}%',
          ]
        : <Object?>['%${commodity.trim().toLowerCase()}%'];

    final List<Map<String, Object?>> rows = await db.query(
      DbTables.mandiPriceCache,
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'fetched_at DESC',
      limit: limit,
    );
    return rows.map(MandiPriceCache.fromMap).toList();
  }

  /// Computes percentage change ONLY when a comparable historical record exists
  /// for the exact same commodity, market, variety, grade, and unit.
  double? computeMandiPriceChangePct(
    MandiPriceCache current,
    List<MandiPriceCache> candidates,
  ) {
    final String cComm = current.commodity.trim().toLowerCase();
    final String cMkt = current.marketName.trim().toLowerCase();
    final String cVar = (current.variety ?? '').trim().toLowerCase();
    final String cGrade = (current.grade ?? '').trim().toLowerCase();
    final String cUnit = current.unitName.trim().toLowerCase();

    for (final MandiPriceCache prev in candidates) {
      if (prev.id == current.id) continue;
      if (prev.commodity.trim().toLowerCase() != cComm) continue;
      if (prev.marketName.trim().toLowerCase() != cMkt) continue;
      if ((prev.variety ?? '').trim().toLowerCase() != cVar) continue;
      if ((prev.grade ?? '').trim().toLowerCase() != cGrade) continue;
      if (prev.unitName.trim().toLowerCase() != cUnit) continue;
      if (prev.modalPricePaise <= 0) continue;

      final bool strictlyOlder = (current.reportedDate != null &&
              prev.reportedDate != null &&
              prev.reportedDate != current.reportedDate) ||
          prev.fetchedAt.isBefore(current.fetchedAt);
      if (!strictlyOlder) continue;

      return ((current.modalPricePaise - prev.modalPricePaise) /
              prev.modalPricePaise) *
          100.0;
    }
    return null;
  }

  // --- Mandi Price Alerts ---

  Future<MandiPriceAlert> createMandiPriceAlert(MandiPriceAlert alert) async {
    final Database db = await databaseService.database;
    await db.insert(
      DbTables.mandiPriceAlerts,
      alert.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return alert;
  }

  Future<List<MandiPriceAlert>> listMandiPriceAlerts(String ownerId) async {
    final Database db = await databaseService.database;
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.mandiPriceAlerts,
      where: 'owner_id = ? AND is_active = 1',
      whereArgs: <Object?>[ownerId],
      orderBy: 'created_at DESC',
    );
    return rows.map(MandiPriceAlert.fromMap).toList();
  }

  Future<void> markMandiAlertTriggered(String alertId, DateTime whenUtc) async {
    final Database db = await databaseService.database;
    await db.update(
      DbTables.mandiPriceAlerts,
      <String, Object?>{
        'last_triggered_at': whenUtc.toUtc().toIso8601String(),
        'updated_at': whenUtc.toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[alertId],
    );
  }

  // --- YouTube Video Metadata Cache ---

  Future<void> upsertYoutubeVideos(List<YoutubeVideoItem> videos) async {
    if (videos.isEmpty) return;
    final Database db = await databaseService.database;
    final Batch batch = db.batch();
    for (final YoutubeVideoItem v in videos) {
      batch.insert(
        DbTables.youtubeVideoCache,
        v.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<YoutubeVideoItem>> listCachedYoutubeVideos({
    String? queryTag,
    String? languageCode,
  }) async {
    final Database db = await databaseService.database;
    final List<String> clauses = <String>[];
    final List<Object?> args = <Object?>[];
    if (queryTag != null && queryTag.trim().isNotEmpty) {
      clauses.add('(LOWER(query_tag) LIKE ? OR LOWER(title) LIKE ?)');
      final String q = '%${queryTag.trim().toLowerCase()}%';
      args.add(q);
      args.add(q);
    }
    if (languageCode != null && languageCode.trim().isNotEmpty) {
      clauses.add('language_code = ?');
      args.add(languageCode.trim().toLowerCase());
    }
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.youtubeVideoCache,
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'is_credible_institution DESC, fetched_at DESC',
      limit: 30,
    );
    return rows.map(YoutubeVideoItem.fromMap).toList();
  }

  // --- Sustainability Metrics (only real recorded values) ---

  Future<SustainabilityMetricsSnapshot> computeSustainabilityMetrics(
    String ownerId,
  ) async {
    final Database db = await databaseService.database;
    final List<Map<String, Object?>> harvestRows = await db.query(
      DbTables.harvestRecords,
      where: 'owner_id = ? AND is_deleted = 0',
      whereArgs: <Object?>[ownerId],
    );
    double totalWaste = 0;
    double recoverableWaste = 0;
    for (final Map<String, Object?> r in harvestRows) {
      final double rec = (r['recoverable_waste_kg'] as num?)?.toDouble() ?? 0;
      final double un = (r['unusable_waste_kg'] as num?)?.toDouble() ?? 0;
      recoverableWaste += rec;
      totalWaste += rec + un;
    }

    final List<Map<String, Object?>> wasteRows = await db.query(
      DbTables.wasteListings,
      where: 'owner_id = ? AND is_deleted = 0',
      whereArgs: <Object?>[ownerId],
    );
    double completedWaste = 0;
    double draftWaste = 0;
    for (final Map<String, Object?> w in wasteRows) {
      final double qty = (w['quantity_kg'] as num?)?.toDouble() ?? 0;
      final String status = (w['status'] as String?) ?? 'draft';
      if (status == 'completed') {
        completedWaste += qty;
      } else if (status != 'archived') {
        draftWaste += qty;
      }
    }

    final List<Map<String, Object?>> wasteIncomeRows = await db.query(
      DbTables.incomeRecords,
      where:
          "owner_id = ? AND is_deleted = 0 AND LOWER(source_type) LIKE '%waste%'",
      whereArgs: <Object?>[ownerId],
    );
    int wasteIncomePaise = 0;
    for (final Map<String, Object?> inc in wasteIncomeRows) {
      wasteIncomePaise += (inc['amount_paise'] as int?) ?? 0;
    }

    final List<Map<String, Object?>> eqRows = await db.query(
      DbTables.equipmentListings,
      where: 'owner_id = ? AND is_deleted = 0',
      whereArgs: <Object?>[ownerId],
    );

    return SustainabilityMetricsSnapshot(
      totalHarvestWasteKg: totalWaste,
      recoverableWasteKg: recoverableWaste,
      completedRecycledOrSoldWasteKg: completedWaste,
      pendingDraftWasteKg: draftWaste,
      recordedWasteIncomePaise: wasteIncomePaise,
      equipmentListingsCount: eqRows.length,
    );
  }
}
