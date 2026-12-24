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

  // --- Mandi Price Cache ---

  Future<List<MandiPriceCache>> listCachedMandiPrices({
    String? query,
  }) async {
    final Database db = await databaseService.database;
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.mandiPriceCache,
      where: query != null && query.trim().isNotEmpty
          ? '(LOWER(commodity) LIKE ? OR LOWER(market_name) LIKE ?)'
          : null,
      whereArgs: query != null && query.trim().isNotEmpty
          ? <Object?>[
              '%${query.trim().toLowerCase()}%',
              '%${query.trim().toLowerCase()}%',
            ]
          : null,
      orderBy: 'fetched_at DESC',
    );
    return rows.map(MandiPriceCache.fromMap).toList();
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
