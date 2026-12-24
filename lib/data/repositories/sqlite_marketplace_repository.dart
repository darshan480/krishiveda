import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/marketplace_models.dart';
import '../models/supporting_models.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [MarketplaceRepository] and Phase 9 local
/// marketplace modules with strict `owner_id` isolation and atomic sync queue.
class SqliteMarketplaceRepository extends SqliteBaseRepository
    implements MarketplaceRepository {
  const SqliteMarketplaceRepository(super.databaseService);

  // --- Waste-to-Wealth ---

  @override
  Future<WasteListing> createWasteListing(WasteListing listing) async {
    await insertWithSync(table: DbTables.wasteListings, entity: listing);
    return listing;
  }

  Future<WasteListing> updateWasteListing(WasteListing listing) async {
    await updateWithSync(table: DbTables.wasteListings, entity: listing);
    return listing;
  }

  Future<List<WasteListing>> listWasteListingsByOwner(
    String ownerId, {
    String? category,
    String? status,
    String? query,
  }) async {
    final List<String> clauses = <String>[];
    final List<Object?> args = <Object?>[];
    if (category != null && category != 'all') {
      clauses.add('waste_type = ?');
      args.add(category);
    }
    if (status != null && status != 'all') {
      clauses.add('status = ?');
      args.add(status);
    }
    if (query != null && query.trim().isNotEmpty) {
      clauses.add('(LOWER(waste_type) LIKE ? OR LOWER(COALESCE(title, \'\')) LIKE ? OR LOWER(COALESCE(location_name, \'\')) LIKE ?)');
      final String q = '%${query.trim().toLowerCase()}%';
      args.addAll(<Object?>[q, q, q]);
    }
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.wasteListings,
      ownerId: ownerId,
      extraWhere: clauses.isEmpty ? null : clauses.join(' AND '),
      extraArgs: args,
      orderBy: 'updated_at DESC',
    );
    return rows.map(WasteListing.fromMap).toList();
  }

  @override
  Future<List<WasteListing>> listActiveWasteListings({
    String? locationFilter,
  }) async {
    final db = await databaseService.database;
    final List<String> where = <String>[
      'is_deleted = 0',
      "status IN ('active', 'pending_sync', 'published')",
    ];
    final List<Object?> args = <Object?>[];
    if (locationFilter != null && locationFilter.trim().isNotEmpty) {
      where.add('LOWER(COALESCE(location_name, \'\')) LIKE ?');
      args.add('%${locationFilter.trim().toLowerCase()}%');
    }
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.wasteListings,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'updated_at DESC',
    );
    return rows.map(WasteListing.fromMap).toList();
  }

  // --- Agricultural Produce ---

  Future<ProduceListing> createProduceListing(ProduceListing listing) async {
    await insertWithSync(table: DbTables.produceListings, entity: listing);
    return listing;
  }

  Future<ProduceListing> updateProduceListing(ProduceListing listing) async {
    await updateWithSync(table: DbTables.produceListings, entity: listing);
    return listing;
  }

  Future<List<ProduceListing>> listProduceListingsByOwner(
    String ownerId, {
    String? status,
    String? query,
  }) async {
    final List<String> clauses = <String>[];
    final List<Object?> args = <Object?>[];
    if (status != null && status != 'all') {
      clauses.add('status = ?');
      args.add(status);
    }
    if (query != null && query.trim().isNotEmpty) {
      clauses.add('(LOWER(crop_name) LIKE ? OR LOWER(COALESCE(location_name, \'\')) LIKE ?)');
      final String q = '%${query.trim().toLowerCase()}%';
      args.addAll(<Object?>[q, q]);
    }
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.produceListings,
      ownerId: ownerId,
      extraWhere: clauses.isEmpty ? null : clauses.join(' AND '),
      extraArgs: args,
      orderBy: 'updated_at DESC',
    );
    return rows.map(ProduceListing.fromMap).toList();
  }

  // --- Buyer Requirements ---

  Future<BuyerRequirement> createBuyerRequirement(BuyerRequirement req) async {
    await insertWithSync(table: DbTables.buyerRequirements, entity: req);
    return req;
  }

  Future<List<BuyerRequirement>> listBuyerRequirementsByOwner(
    String ownerId,
  ) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.buyerRequirements,
      ownerId: ownerId,
      orderBy: 'updated_at DESC',
    );
    return rows.map(BuyerRequirement.fromMap).toList();
  }

  Future<List<BuyerRequirement>> listOpenBuyerRequirements({
    bool? isWasteRequirement,
    String? ownerId,
  }) async {
    final db = await databaseService.database;
    final List<String> where = <String>['is_deleted = 0', "status = 'open'"];
    final List<Object?> args = <Object?>[];
    if (isWasteRequirement != null) {
      where.add('is_waste_requirement = ?');
      args.add(isWasteRequirement ? 1 : 0);
    }
    if (ownerId != null) {
      where.add('owner_id = ?');
      args.add(ownerId);
    }
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.buyerRequirements,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'updated_at DESC',
    );
    return rows.map(BuyerRequirement.fromMap).toList();
  }

  // --- Equipment & Cold Storage ---

  Future<EquipmentListing> createEquipmentListing(
    EquipmentListing listing,
  ) async {
    await insertWithSync(table: DbTables.equipmentListings, entity: listing);
    return listing;
  }

  Future<EquipmentListing> updateEquipmentListing(
    EquipmentListing listing,
  ) async {
    await updateWithSync(table: DbTables.equipmentListings, entity: listing);
    return listing;
  }

  Future<List<EquipmentListing>> listEquipmentListings({
    required String ownerId,
    String? category,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.equipmentListings,
      ownerId: ownerId,
      extraWhere:
          category != null && category != 'all' ? 'category = ?' : null,
      extraArgs: category != null && category != 'all'
          ? <Object?>[category]
          : const <Object?>[],
      orderBy: 'updated_at DESC',
    );
    return rows.map(EquipmentListing.fromMap).toList();
  }

  Future<ColdStorageListing> createColdStorageListing(
    ColdStorageListing listing,
  ) async {
    await insertWithSync(table: DbTables.coldStorageListings, entity: listing);
    return listing;
  }

  Future<List<ColdStorageListing>> listColdStorageListings({
    required String ownerId,
    String? locationQuery,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.coldStorageListings,
      ownerId: ownerId,
      extraWhere: locationQuery != null && locationQuery.trim().isNotEmpty
          ? 'LOWER(location_name) LIKE ?'
          : null,
      extraArgs: locationQuery != null && locationQuery.trim().isNotEmpty
          ? <Object?>['%${locationQuery.trim().toLowerCase()}%']
          : const <Object?>[],
      orderBy: 'updated_at DESC',
    );
    return rows.map(ColdStorageListing.fromMap).toList();
  }

  // --- Marketplace Requests & Lifecycle ---

  Future<MarketplaceRequest> createMarketplaceRequest(
    MarketplaceRequest request,
  ) async {
    await insertWithSync(table: DbTables.marketplaceRequests, entity: request);
    return request;
  }

  Future<List<MarketplaceRequest>> listMarketplaceRequestsByOwner(
    String ownerId,
  ) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.marketplaceRequests,
      ownerId: ownerId,
      orderBy: 'updated_at DESC',
    );
    return rows.map(MarketplaceRequest.fromMap).toList();
  }

  Future<MarketplaceRequest> transitionRequestStatus({
    required String requestId,
    required String ownerId,
    required String nextStatus,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.marketplaceRequests,
      id: requestId,
      ownerId: ownerId,
    );
    if (row == null) {
      throw AppDatabaseException(
        'MarketplaceRequest $requestId not found for owner $ownerId.',
      );
    }
    final MarketplaceRequest current = MarketplaceRequest.fromMap(row);
    if (!current.canTransitionTo(nextStatus)) {
      throw ValidationException(
        'Invalid status transition from "${current.status}" to "$nextStatus".',
        field: 'status',
      );
    }
    final MarketplaceRequest updated = current.copyWith(
      status: nextStatus,
      version: current.version + 1,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateWithSync(table: DbTables.marketplaceRequests, entity: updated);
    return updated;
  }
}
