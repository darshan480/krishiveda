import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/base_entity.dart';
import '../../data/models/sync_queue_item.dart';
import '../../data/repositories/repository_contracts.dart';
import '../database/database_constants.dart';

/// Outcome of pushing a single queued mutation to cloud storage.
enum RemotePushStatus {
  synced,
  conflict,
  failed,
}

class RemotePushResult {
  const RemotePushResult({
    required this.status,
    this.errorMessage,
  });

  final RemotePushStatus status;
  final String? errorMessage;
}

/// Abstracted remote backend adapter enabling offline & unit testing without
/// requiring a live Supabase project.
abstract interface class RemoteSyncAdapter {
  bool get isAvailable;

  Future<RemotePushResult> pushMutation({
    required String table,
    required String entityId,
    required String operationType,
    required Map<String, Object?> payload,
    required String ownerId,
  });
}

/// Production Supabase PostgreSQL sync adapter respecting RLS and authenticated
/// sessions.
class SupabaseRemoteSyncAdapter implements RemoteSyncAdapter {
  SupabaseRemoteSyncAdapter({this.client});

  final SupabaseClient? client;

  SupabaseClient? get _resolvedClient {
    if (client != null) return client;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  bool get isAvailable {
    final SupabaseClient? c = _resolvedClient;
    return c != null && c.auth.currentSession != null;
  }

  /// Exact PostgreSQL columns deployed in `202612230001_phase11_cloud_schema_and_rls.sql`.
  /// Prevents SQLite-only columns (`sync_status`, `last_synced_at`, local file
  /// paths, etc.) from causing PostgREST `PGRST204` schema-mismatch errors.
  static const Map<String, Set<String>> cloudTableColumns = <String, Set<String>>{
    DbTables.users: <String>{
      'id', 'owner_id', 'full_name', 'email', 'phone', 'preferred_language',
      'primary_role', 'state', 'district', 'village_or_city',
      'profile_completed', 'role_onboarding_completed', 'sync_status',
      'last_synced_at', 'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.userRoles: <String>{
      'id', 'owner_id', 'user_id', 'role_id', 'is_primary', 'badge_label',
      'verification_status', 'version', 'is_deleted', 'created_at',
      'updated_at',
    },
    DbTables.farms: <String>{
      'id', 'owner_id', 'name', 'location_name', 'district', 'state',
      'latitude', 'longitude', 'total_area', 'area_unit', 'farming_method',
      'ownership_type', 'is_archived', 'version', 'is_deleted', 'created_at',
      'updated_at',
    },
    DbTables.farmPlots: <String>{
      'id', 'owner_id', 'farm_id', 'name', 'area', 'area_unit', 'soil_type',
      'soil_ph', 'irrigation_method', 'is_archived', 'version', 'is_deleted',
      'created_at', 'updated_at',
    },
    DbTables.cropRecords: <String>{
      'id', 'owner_id', 'farm_id', 'plot_id', 'crop_name', 'variety',
      'sowing_date', 'expected_harvest_date', 'season', 'growth_stage',
      'status', 'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.harvestRecords: <String>{
      'id', 'owner_id', 'crop_record_id', 'harvested_at', 'quantity_kg',
      'marketable_quantity', 'recoverable_waste_kg', 'unusable_waste_kg',
      'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.farmingTasks: <String>{
      'id', 'owner_id', 'farm_id', 'plot_id', 'crop_record_id', 'title',
      'category', 'priority', 'status', 'due_at', 'is_agent_suggested',
      'is_archived', 'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.expenseRecords: <String>{
      'id', 'owner_id', 'farm_id', 'category', 'description', 'amount_paise',
      'incurred_at', 'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.incomeRecords: <String>{
      'id', 'owner_id', 'farm_id', 'source_type', 'description', 'amount_paise',
      'received_at', 'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.wasteListings: <String>{
      'id', 'owner_id', 'farm_id', 'title', 'waste_type', 'reuse_pathway',
      'quantity_kg', 'contamination_status', 'price_paise', 'location_name',
      'status', 'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.produceListings: <String>{
      'id', 'owner_id', 'farm_id', 'crop_name', 'variety', 'quantity_kg',
      'price_per_kg_paise', 'location_name', 'status', 'version',
      'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.buyerRequirements: <String>{
      'id', 'owner_id', 'commodity_name', 'quantity_kg',
      'max_price_per_kg_paise', 'location_name', 'is_waste_requirement',
      'status', 'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.equipmentListings: <String>{
      'id', 'owner_id', 'equipment_name', 'category', 'hourly_rate_paise',
      'location_name', 'is_available', 'version', 'is_deleted', 'created_at',
      'updated_at',
    },
    DbTables.coldStorageListings: <String>{
      'id', 'owner_id', 'facility_name', 'available_capacity_tons',
      'rate_per_quintal_day_paise', 'location_name', 'version', 'is_deleted',
      'created_at', 'updated_at',
    },
    DbTables.marketplaceRequests: <String>{
      'id', 'owner_id', 'listing_type', 'listing_id', 'requester_id',
      'offered_amount_paise', 'quantity_kg', 'status', 'version', 'is_deleted',
      'created_at', 'updated_at',
    },
    DbTables.communityPosts: <String>{
      'id', 'owner_id', 'author_name', 'category', 'title', 'body',
      'is_reported', 'version', 'is_deleted', 'created_at', 'updated_at',
    },
    DbTables.communityComments: <String>{
      'id', 'owner_id', 'post_id', 'author_name', 'body', 'is_deleted',
      'created_at', 'updated_at',
    },
  };

  /// Filters [payload] to only columns present in Supabase for [table].
  static Map<String, Object?>? sanitizeCloudPayload(
    String table,
    Map<String, Object?> payload,
  ) {
    final Set<String>? allowed = cloudTableColumns[table];
    if (allowed == null) return null;
    final Map<String, Object?> filtered = <String, Object?>{};
    for (final MapEntry<String, Object?> entry in payload.entries) {
      if (allowed.contains(entry.key)) {
        filtered[entry.key] = entry.value;
      }
    }
    return filtered;
  }

  @override
  Future<RemotePushResult> pushMutation({
    required String table,
    required String entityId,
    required String operationType,
    required Map<String, Object?> payload,
    required String ownerId,
  }) async {
    final SupabaseClient? client = _resolvedClient;
    if (client == null || client.auth.currentSession == null) {
      return const RemotePushResult(
        status: RemotePushStatus.failed,
        errorMessage: 'Supabase session unavailable (offline).',
      );
    }

    final Map<String, Object?>? sanitized = sanitizeCloudPayload(table, payload);
    if (sanitized == null) {
      // Local-only tables (e.g., soil_profiles, agent_activities, notifications)
      // are intentionally excluded from cloud exposure.
      return const RemotePushResult(status: RemotePushStatus.synced);
    }

    try {
      // Conflict check for critical transactional tables
      if (SyncEngine.criticalConflictTables.contains(table) &&
          operationType == 'update') {
        final List<dynamic> remote = await client
            .from(table)
            .select('version')
            .eq('id', entityId)
            .eq('owner_id', ownerId)
            .limit(1);
        if (remote.isNotEmpty) {
          final int remoteVer = (remote.first['version'] as int?) ?? 1;
          final int localVer = (sanitized['version'] as int?) ?? 1;
          if (remoteVer >= localVer) {
            return RemotePushResult(
              status: RemotePushStatus.conflict,
              errorMessage:
                  'Remote version ($remoteVer) >= local version ($localVer) on $table.',
            );
          }
        }
      }

      if (operationType == 'delete') {
        await client
            .from(table)
            .update(<String, Object?>{'is_deleted': 1})
            .eq('id', entityId)
            .eq('owner_id', ownerId);
      } else {
        await client.from(table).upsert(sanitized);
      }
      return const RemotePushResult(status: RemotePushStatus.synced);
    } catch (error) {
      return RemotePushResult(
        status: RemotePushStatus.failed,
        errorMessage: error.toString(),
      );
    }
  }
}

/// Summary snapshot exposed to [SyncStatusScreen].
class SyncStatusSnapshot {
  const SyncStatusSnapshot({
    required this.pendingCount,
    required this.failedCount,
    required this.conflictCount,
    required this.isSyncing,
    this.lastSyncedAtUtc,
    this.lastError,
  });

  final int pendingCount;
  final int failedCount;
  final int conflictCount;
  final bool isSyncing;
  final DateTime? lastSyncedAtUtc;
  final String? lastError;
}

/// Dependency-aware, account-scoped offline-to-online synchronization engine.
class SyncEngine extends ChangeNotifier {
  SyncEngine({
    required this.syncRepository,
    required this.remoteAdapter,
    this.maxRetries = 5,
  });

  final SyncRepository syncRepository;
  final RemoteSyncAdapter remoteAdapter;
  final int maxRetries;

  static const Set<String> criticalConflictTables = <String>{
    DbTables.expenseRecords,
    DbTables.incomeRecords,
    DbTables.marketplaceRequests,
    DbTables.loanRecords,
  };

  static const List<String> dependencyOrder = <String>[
    DbTables.users,
    DbTables.userRoles,
    DbTables.farms,
    DbTables.farmPlots,
    DbTables.cropRecords,
    DbTables.harvestRecords,
    DbTables.farmingTasks,
    DbTables.expenseRecords,
    DbTables.incomeRecords,
    DbTables.wasteListings,
    DbTables.produceListings,
    DbTables.buyerRequirements,
    DbTables.equipmentListings,
    DbTables.coldStorageListings,
    DbTables.marketplaceRequests,
    DbTables.communityPosts,
    DbTables.communityComments,
  ];

  bool _isSyncing = false;
  DateTime? _lastSyncedAtUtc;
  String? _lastError;
  int _pendingCount = 0;
  int _failedCount = 0;
  int _conflictCount = 0;

  SyncStatusSnapshot get snapshot => SyncStatusSnapshot(
        pendingCount: _pendingCount,
        failedCount: _failedCount,
        conflictCount: _conflictCount,
        isSyncing: _isSyncing,
        lastSyncedAtUtc: _lastSyncedAtUtc,
        lastError: _lastError,
      );

  Future<void> refreshCounts(String ownerId) async {
    final List<SyncQueueItem> pending =
        await syncRepository.listPending(ownerId: ownerId, limit: 500);
    final List<SyncQueueItem> failed =
        await syncRepository.listByStatus(SyncStatus.failed, ownerId: ownerId);
    final List<SyncQueueItem> conflicts =
        await syncRepository.listByStatus(SyncStatus.conflict, ownerId: ownerId);
    _pendingCount = pending.length;
    _failedCount = failed.length;
    _conflictCount = conflicts.length;
    notifyListeners();
  }

  /// Synchronizes all pending items strictly owned by [ownerId] in dependency order.
  Future<SyncStatusSnapshot> synchronizeNow(String ownerId) async {
    if (_isSyncing) return snapshot;
    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      if (!remoteAdapter.isAvailable) {
        _lastError = 'Cloud session unavailable. Local records remain queued safely.';
        await refreshCounts(ownerId);
        return snapshot;
      }

      final List<SyncQueueItem> items =
          await syncRepository.listPending(ownerId: ownerId, limit: 200);

      items.sort((SyncQueueItem a, SyncQueueItem b) {
        final int idxA = dependencyOrder.indexOf(a.entityType);
        final int idxB = dependencyOrder.indexOf(b.entityType);
        final int orderA = idxA == -1 ? 999 : idxA;
        final int orderB = idxB == -1 ? 999 : idxB;
        if (orderA != orderB) return orderA.compareTo(orderB);
        return a.createdAt.compareTo(b.createdAt);
      });

      for (final SyncQueueItem item in items) {
        if (item.ownerId != ownerId) continue;
        if (item.retryCount >= maxRetries) continue;

        final Map<String, Object?> payload = item.payloadJson == null
            ? <String, Object?>{}
            : (jsonDecode(item.payloadJson!) as Map<String, dynamic>)
                .cast<String, Object?>();

        final RemotePushResult res = await remoteAdapter.pushMutation(
          table: item.entityType,
          entityId: item.entityId,
          operationType: item.operationType.value,
          payload: payload,
          ownerId: ownerId,
        );

        switch (res.status) {
          case RemotePushStatus.synced:
            await syncRepository.markSynced(item.id);
            _lastSyncedAtUtc = DateTime.now().toUtc();
          case RemotePushStatus.conflict:
            await syncRepository.markConflict(
              item.id,
              res.errorMessage ?? 'Revision conflict detected.',
            );
            _lastError = res.errorMessage;
          case RemotePushStatus.failed:
            await syncRepository.markFailed(
              item.id,
              res.errorMessage ?? 'Remote sync failed.',
            );
            _lastError = res.errorMessage;
        }
      }

      await refreshCounts(ownerId);
      return snapshot;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Re-queues failed items (within retry bound) and attempts sync again.
  Future<SyncStatusSnapshot> retryFailed(String ownerId) async {
    final List<SyncQueueItem> failed =
        await syncRepository.listByStatus(SyncStatus.failed, ownerId: ownerId);
    for (final SyncQueueItem item in failed) {
      if (item.retryCount < maxRetries) {
        await syncRepository.enqueue(
          SyncQueueItem(
            ownerId: item.ownerId,
            entityType: item.entityType,
            entityId: item.entityId,
            operationType: item.operationType,
            payloadJson: item.payloadJson,
            retryCount: item.retryCount,
          ),
        );
        await syncRepository.markSynced(item.id);
      }
    }
    return synchronizeNow(ownerId);
  }
}
