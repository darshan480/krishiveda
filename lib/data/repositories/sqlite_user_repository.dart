import 'package:sqflite/sqflite.dart';

import '../../core/database/database_constants.dart';
import '../../core/errors/database_exceptions.dart';
import '../models/base_entity.dart';
import '../models/sync_queue_item.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';
import 'repository_contracts.dart';
import 'sqlite_base_repository.dart';

/// SQLite implementation of [UserRepository] supporting multi-role users and
/// farmer profiles without storing authentication secrets.
class SqliteUserRepository extends SqliteBaseRepository
    implements UserRepository {
  const SqliteUserRepository(super.databaseService);

  @override
  Future<UserModel> createUser(
    UserModel user, {
    List<UserRole>? initialRoles,
  }) async {
    user.validate();
    final List<UserRole> rolesToAssign =
        (initialRoles == null || initialRoles.isEmpty)
            ? <UserRole>[user.primaryRole]
            : initialRoles.toSet().toList();

    final Map<String, Object?> userMap = user.toMap();

    await databaseService.runInTransaction((Transaction txn) async {
      await txn.insert(
        DbTables.users,
        userMap,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      await enqueueSyncInTxn(
        txn: txn,
        ownerId: user.ownerId,
        entityType: DbTables.users,
        entityId: user.id,
        operationType: SyncOperationType.create,
        payload: userMap,
      );

      for (final UserRole role in rolesToAssign) {
        final UserRoleAssignment assignment = UserRoleAssignment(
          userId: user.id,
          role: role,
          isPrimary: role == user.primaryRole,
          ownerId: user.ownerId,
        );
        assignment.validate();
        final Map<String, Object?> roleMap = assignment.toMap();
        await txn.insert(
          DbTables.userRoles,
          roleMap,
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
        await enqueueSyncInTxn(
          txn: txn,
          ownerId: user.ownerId,
          entityType: DbTables.userRoles,
          entityId: assignment.id,
          operationType: SyncOperationType.create,
          payload: roleMap,
        );
      }
    });

    return user;
  }

  @override
  Future<UserModel?> findById(String userId) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.users,
      id: userId,
      ownerId: userId,
    );
    return row == null ? null : UserModel.fromMap(row);
  }

  @override
  Future<UserModel> updateUser(UserModel user) async {
    final int count = await updateWithSync(table: DbTables.users, entity: user);
    if (count == 0) {
      throw AppDatabaseException('User ${user.id} not found for update.');
    }
    final UserModel? refreshed = await findById(user.id);
    return refreshed ?? user;
  }

  @override
  Future<void> deleteUser(String userId) async {
    final Database db = await databaseService.database;
    await databaseService.runInTransaction((Transaction txn) async {
      final int deleted = await txn.delete(
        DbTables.users,
        where: '${DbColumns.id} = ?',
        whereArgs: <Object?>[userId],
      );
      if (deleted > 0) {
        await enqueueSyncInTxn(
          txn: txn,
          ownerId: userId,
          entityType: DbTables.users,
          entityId: userId,
          operationType: SyncOperationType.delete,
          payload: <String, Object?>{'id': userId},
        );
      }
    });
    assert(db.isOpen);
  }

  @override
  Future<UserRoleAssignment> assignRole(
    String userId,
    UserRole role, {
    bool isPrimary = false,
    String? badgeLabel,
  }) async {
    late UserRoleAssignment result;
    await databaseService.runInTransaction((Transaction txn) async {
      result = await _upsertRoleInTxn(
        txn: txn,
        userId: userId,
        role: role,
        isPrimary: isPrimary,
        badgeLabel: badgeLabel,
      );
    });
    return result;
  }

  Future<UserRoleAssignment> _upsertRoleInTxn({
    required Transaction txn,
    required String userId,
    required UserRole role,
    required bool isPrimary,
    String? badgeLabel,
  }) async {
    final List<Map<String, Object?>> existing = await txn.query(
      DbTables.userRoles,
      where: 'user_id = ? AND role_id = ?',
      whereArgs: <Object?>[userId, role.id],
      limit: 1,
    );

    if (existing.isEmpty) {
      final UserRoleAssignment assignment = UserRoleAssignment(
        userId: userId,
        role: role,
        isPrimary: isPrimary,
        badgeLabel: badgeLabel,
        ownerId: userId,
      );
      assignment.validate();
      final Map<String, Object?> map = assignment.toMap();
      await txn.insert(DbTables.userRoles, map);
      await enqueueSyncInTxn(
        txn: txn,
        ownerId: userId,
        entityType: DbTables.userRoles,
        entityId: assignment.id,
        operationType: SyncOperationType.create,
        payload: map,
      );
      return assignment;
    }

    final UserRoleAssignment current =
        UserRoleAssignment.fromMap(existing.first);
    final UserRoleAssignment reactivated = current.copyWith(
      badgeLabel: badgeLabel ?? current.badgeLabel,
      isPrimary: isPrimary,
      isDeleted: false,
      version: current.version + 1,
      updatedAt: DateTime.now().toUtc(),
      syncStatus: SyncStatus.pending,
    );
    final Map<String, Object?> map = reactivated.toMap();
    await txn.update(
      DbTables.userRoles,
      map,
      where: '${DbColumns.id} = ? AND ${DbColumns.ownerId} = ?',
      whereArgs: <Object?>[reactivated.id, userId],
    );
    await enqueueSyncInTxn(
      txn: txn,
      ownerId: userId,
      entityType: DbTables.userRoles,
      entityId: reactivated.id,
      operationType: SyncOperationType.update,
      payload: map,
    );
    return reactivated;
  }

  @override
  Future<List<UserRoleAssignment>> getRolesForUser(String userId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.userRoles,
      ownerId: userId,
      extraWhere: 'user_id = ?',
      extraArgs: <Object?>[userId],
      orderBy: 'is_primary DESC, assigned_at ASC',
    );
    return rows.map(UserRoleAssignment.fromMap).toList();
  }

  @override
  Future<List<UserRoleAssignment>> replaceRoles(
    String userId,
    List<UserRole> roles, {
    UserRole? primaryRole,
  }) async {
    final List<UserRole> uniqueRoles = roles.toSet().toList();
    if (uniqueRoles.isEmpty) {
      throw const ValidationException(
        'At least one role must be selected.',
        field: 'roles',
      );
    }

    final UserRole resolvedPrimary = (primaryRole != null &&
            uniqueRoles.contains(primaryRole))
        ? primaryRole
        : uniqueRoles.first;

    await databaseService.runInTransaction((Transaction txn) async {
      final List<Map<String, Object?>> activeRows = await txn.query(
        DbTables.userRoles,
        where: 'user_id = ? AND ${DbColumns.ownerId} = ? AND ${DbColumns.isDeleted} = 0',
        whereArgs: <Object?>[userId, userId],
      );

      for (final Map<String, Object?> row in activeRows) {
        final UserRole existingRole = UserRole.fromId(row['role_id'] as String?);
        if (!uniqueRoles.contains(existingRole)) {
          final String rowId = row[DbColumns.id]! as String;
          await txn.update(
            DbTables.userRoles,
            <String, Object?>{
              DbColumns.isDeleted: 1,
              'is_primary': 0,
              DbColumns.updatedAt: ModelCodec.toUtcIso(DateTime.now()),
              DbColumns.syncStatus: SyncStatus.pending.value,
            },
            where: '${DbColumns.id} = ? AND ${DbColumns.ownerId} = ?',
            whereArgs: <Object?>[rowId, userId],
          );
          await enqueueSyncInTxn(
            txn: txn,
            ownerId: userId,
            entityType: DbTables.userRoles,
            entityId: rowId,
            operationType: SyncOperationType.delete,
          );
        }
      }

      for (final UserRole role in uniqueRoles) {
        await _upsertRoleInTxn(
          txn: txn,
          userId: userId,
          role: role,
          isPrimary: role == resolvedPrimary,
        );
      }

      await txn.update(
        DbTables.users,
        <String, Object?>{
          'primary_role': resolvedPrimary.id,
          'role_onboarding_completed': 1,
          DbColumns.updatedAt: ModelCodec.toUtcIso(DateTime.now()),
          DbColumns.syncStatus: SyncStatus.pending.value,
        },
        where: '${DbColumns.id} = ? AND ${DbColumns.ownerId} = ?',
        whereArgs: <Object?>[userId, userId],
      );
    });

    return getRolesForUser(userId);
  }

  @override
  Future<void> setPrimaryRole(String userId, UserRole role) async {
    final List<UserRoleAssignment> current = await getRolesForUser(userId);
    final List<UserRole> roles =
        current.map((UserRoleAssignment r) => r.role).toList();
    if (!roles.contains(role)) {
      throw ValidationException(
        'Cannot activate unassigned role ${role.displayName}.',
        field: 'role',
      );
    }
    await replaceRoles(userId, roles, primaryRole: role);
  }

  @override
  Future<void> removeRole(String userId, UserRole role) async {
    final List<UserRoleAssignment> active = await getRolesForUser(userId);
    if (active.length <= 1 &&
        active.any((UserRoleAssignment r) => r.role == role)) {
      throw const ValidationException(
        'At least one active role is required.',
        field: 'role',
      );
    }

    final List<UserRole> remaining = active
        .where((UserRoleAssignment r) => r.role != role)
        .map((UserRoleAssignment r) => r.role)
        .toList();
    if (remaining.length == active.length) {
      return;
    }

    final UserRole nextPrimary = active
        .firstWhere(
          (UserRoleAssignment r) => r.role != role,
          orElse: () => active.first,
        )
        .role;
    await replaceRoles(userId, remaining, primaryRole: nextPrimary);
  }

  @override
  Future<FarmerProfile> saveFarmerProfile(FarmerProfile profile) async {
    profile.validate();
    final FarmerProfile? existing = await getFarmerProfile(profile.userId);
    if (existing == null) {
      await insertWithSync(table: DbTables.farmerProfiles, entity: profile);
      return profile;
    }

    final FarmerProfile updated = FarmerProfile(
      id: existing.id,
      userId: profile.userId,
      experienceYears: profile.experienceYears,
      primaryCrops: profile.primaryCrops,
      approxLandArea: profile.approxLandArea,
      landAreaUnit: profile.landAreaUnit,
      primaryFarmingType: profile.primaryFarmingType,
      district: profile.district,
      state: profile.state,
      ownerId: existing.ownerId,
      version: existing.version,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateWithSync(table: DbTables.farmerProfiles, entity: updated);
    return (await getFarmerProfile(profile.userId)) ?? updated;
  }

  @override
  Future<FarmerProfile?> getFarmerProfile(String userId) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.farmerProfiles,
      ownerId: userId,
      extraWhere: 'user_id = ?',
      extraArgs: <Object?>[userId],
    );
    return rows.isEmpty ? null : FarmerProfile.fromMap(rows.first);
  }
}
