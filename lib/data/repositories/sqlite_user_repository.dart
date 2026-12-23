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
    final List<UserRole> rolesToAssign = (initialRoles == null || initialRoles.isEmpty)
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
    final UserRoleAssignment assignment = UserRoleAssignment(
      userId: userId,
      role: role,
      isPrimary: isPrimary,
      badgeLabel: badgeLabel,
      ownerId: userId,
    );
    await insertWithSync(table: DbTables.userRoles, entity: assignment);
    return assignment;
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
  Future<void> removeRole(String userId, UserRole role) async {
    await databaseService.runInTransaction((Transaction txn) async {
      final List<Map<String, Object?>> existing = await txn.query(
        DbTables.userRoles,
        where: 'user_id = ? AND role_id = ? AND ${DbColumns.isDeleted} = 0',
        whereArgs: <Object?>[userId, role.id],
      );
      if (existing.isEmpty) {
        return;
      }
      final String roleRecordId = existing.first[DbColumns.id]! as String;
      await txn.update(
        DbTables.userRoles,
        <String, Object?>{
          DbColumns.isDeleted: 1,
          DbColumns.updatedAt: ModelCodec.toUtcIso(DateTime.now()),
          DbColumns.syncStatus: SyncStatus.pending.value,
        },
        where: '${DbColumns.id} = ? AND ${DbColumns.ownerId} = ?',
        whereArgs: <Object?>[roleRecordId, userId],
      );
      await enqueueSyncInTxn(
        txn: txn,
        ownerId: userId,
        entityType: DbTables.userRoles,
        entityId: roleRecordId,
        operationType: SyncOperationType.delete,
      );
    });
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
