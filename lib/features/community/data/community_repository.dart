import '../../../core/database/database_constants.dart';
import '../../../core/errors/database_exceptions.dart';
import '../../../data/models/base_entity.dart';
import '../../../data/repositories/sqlite_base_repository.dart';

/// Community post stored locally in SQLite (`community_posts`) and queued for
/// Supabase cloud synchronization (`owner_id` scoped).
class CommunityPost extends SyncableEntity {
  CommunityPost({
    super.id,
    required super.ownerId,
    required this.authorName,
    this.category = 'general',
    required this.title,
    required this.body,
    this.isReported = false,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String authorName;
  final String category;
  final String title;
  final String body;
  final bool isReported;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireNonEmpty(authorName, 'authorName');
    ModelCodec.requireNonEmpty(category, 'category');
    ModelCodec.requireNonEmpty(title, 'title');
    ModelCodec.requireNonEmpty(body, 'body');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'author_name': authorName.trim(),
        'category': category.trim(),
        'title': title.trim(),
        'body': body.trim(),
        'is_reported': ModelCodec.boolToInt(isReported),
      };

  static CommunityPost fromMap(Map<String, Object?> map) => CommunityPost(
        id: map['id'] as String,
        ownerId: map['owner_id'] as String,
        authorName: map['author_name'] as String,
        category: (map['category'] as String?) ?? 'general',
        title: map['title'] as String,
        body: map['body'] as String,
        isReported: ModelCodec.intToBool(map['is_reported']),
        syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
        lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
        version: (map['version'] as int?) ?? 1,
        isDeleted: ModelCodec.intToBool(map['is_deleted']),
        createdAt: ModelCodec.parseUtc(map['created_at']),
        updatedAt: ModelCodec.parseUtc(map['updated_at']),
      );

  CommunityPost copyWith({
    String? category,
    String? title,
    String? body,
    bool? isReported,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) =>
      CommunityPost(
        id: id,
        ownerId: ownerId,
        authorName: authorName,
        category: category ?? this.category,
        title: title ?? this.title,
        body: body ?? this.body,
        isReported: isReported ?? this.isReported,
        syncStatus: syncStatus,
        lastSyncedAt: lastSyncedAt,
        version: version ?? this.version,
        isDeleted: isDeleted ?? this.isDeleted,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now().toUtc(),
      );
}

/// Comment attached to a [CommunityPost].
class CommunityComment extends SyncableEntity {
  CommunityComment({
    super.id,
    required super.ownerId,
    required this.postId,
    required this.authorName,
    required this.body,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  });

  final String postId;
  final String authorName;
  final String body;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(postId, 'postId');
    ModelCodec.requireNonEmpty(authorName, 'authorName');
    ModelCodec.requireNonEmpty(body, 'body');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'post_id': postId,
        'author_name': authorName.trim(),
        'body': body.trim(),
      };

  static CommunityComment fromMap(Map<String, Object?> map) => CommunityComment(
        id: map['id'] as String,
        ownerId: map['owner_id'] as String,
        postId: map['post_id'] as String,
        authorName: map['author_name'] as String,
        body: map['body'] as String,
        syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
        lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
        version: (map['version'] as int?) ?? 1,
        isDeleted: ModelCodec.intToBool(map['is_deleted']),
        createdAt: ModelCodec.parseUtc(map['created_at']),
        updatedAt: ModelCodec.parseUtc(map['updated_at']),
      );
}

/// SQLite repository for Farmer Community posts and comments with atomic
/// sync queue recording and owner isolation.
class SqliteCommunityRepository extends SqliteBaseRepository {
  const SqliteCommunityRepository(super.databaseService);

  Future<CommunityPost> createPost(CommunityPost post) async {
    await insertWithSync(table: DbTables.communityPosts, entity: post);
    return post;
  }

  Future<List<CommunityPost>> listPosts({
    required String ownerId,
    String? category,
    String? searchQuery,
  }) async {
    final StringBuffer extraWhere = StringBuffer('1=1');
    final List<Object?> args = <Object?>[];

    if (category != null && category.trim().isNotEmpty && category != 'all') {
      extraWhere.write(' AND category = ?');
      args.add(category.trim());
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      extraWhere.write(' AND (title LIKE ? OR body LIKE ?)');
      final String pattern = '%${searchQuery.trim()}%';
      args.add(pattern);
      args.add(pattern);
    }

    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.communityPosts,
      ownerId: ownerId,
      extraWhere: extraWhere.toString(),
      extraArgs: args,
      orderBy: 'created_at DESC',
    );
    return rows.map(CommunityPost.fromMap).toList();
  }

  Future<CommunityPost> reportPost(
    String postId, {
    required String ownerId,
  }) async {
    final Map<String, Object?>? row = await findRowByIdScoped(
      table: DbTables.communityPosts,
      id: postId,
      ownerId: ownerId,
    );
    if (row == null) {
      throw AppDatabaseException(
        'Community post $postId not found for owner $ownerId.',
      );
    }
    final CommunityPost existing = CommunityPost.fromMap(row);
    final CommunityPost updated = existing.copyWith(
      isReported: true,
      version: existing.version + 1,
      updatedAt: DateTime.now().toUtc(),
    );
    await updateWithSync(table: DbTables.communityPosts, entity: updated);
    return updated;
  }

  Future<void> deletePost(
    String postId, {
    required String ownerId,
  }) async {
    await softDeleteWithSync(
      table: DbTables.communityPosts,
      id: postId,
      ownerId: ownerId,
    );
  }

  Future<CommunityComment> addComment(CommunityComment comment) async {
    final Map<String, Object?>? parentRow = await findRowByIdScoped(
      table: DbTables.communityPosts,
      id: comment.postId,
      ownerId: comment.ownerId,
    );
    if (parentRow == null) {
      throw AppDatabaseException(
        'Cannot comment on post ${comment.postId}: not found for owner ${comment.ownerId}.',
      );
    }
    await insertWithSync(table: DbTables.communityComments, entity: comment);
    return comment;
  }

  Future<List<CommunityComment>> listCommentsForPost(
    String postId, {
    required String ownerId,
  }) async {
    final List<Map<String, Object?>> rows = await queryRowsScoped(
      table: DbTables.communityComments,
      ownerId: ownerId,
      extraWhere: 'post_id = ?',
      extraArgs: <Object?>[postId],
      orderBy: 'created_at ASC',
    );
    return rows.map(CommunityComment.fromMap).toList();
  }
}
