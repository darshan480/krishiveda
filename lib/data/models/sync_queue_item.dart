import '../../core/utils/uuid_generator.dart';
import 'base_entity.dart';

/// Supported local mutation operations queued for future cloud synchronization.
enum SyncOperationType {
  create('create'),
  update('update'),
  delete('delete');

  const SyncOperationType(this.value);
  final String value;

  static SyncOperationType fromString(String? raw) =>
      SyncOperationType.values.firstWhere(
        (SyncOperationType o) => o.value == raw,
        orElse: () => SyncOperationType.create,
      );
}

/// Offline synchronization queue entry recorded atomically alongside local writes.
class SyncQueueItem {
  SyncQueueItem({
    String? id,
    required this.ownerId,
    required this.entityType,
    required this.entityId,
    required this.operationType,
    this.payloadJson,
    this.status = SyncStatus.pending,
    this.retryCount = 0,
    this.lastError,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? UuidGenerator.v4(),
        createdAt = (createdAt ?? DateTime.now()).toUtc(),
        updatedAt = (updatedAt ?? DateTime.now()).toUtc();

  final String id;
  final String ownerId;
  final String entityType;
  final String entityId;
  final SyncOperationType operationType;
  final String? payloadJson;
  final SyncStatus status;
  final int retryCount;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;

  void validate() {
    ModelCodec.requireUuid(id, 'id');
    ModelCodec.requireNonEmpty(ownerId, 'ownerId');
    ModelCodec.requireNonEmpty(entityType, 'entityType');
    ModelCodec.requireNonEmpty(entityId, 'entityId');
    ModelCodec.requireNonNegativeInt(retryCount, 'retryCount');
  }

  SyncQueueItem copyWith({
    SyncStatus? status,
    int? retryCount,
    String? lastError,
    String? payloadJson,
    DateTime? updatedAt,
  }) {
    return SyncQueueItem(
      id: id,
      ownerId: ownerId,
      entityType: entityType,
      entityId: entityId,
      operationType: operationType,
      payloadJson: payloadJson ?? this.payloadJson,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'owner_id': ownerId,
        'entity_type': entityType.trim(),
        'entity_id': entityId.trim(),
        'operation_type': operationType.value,
        'payload_json': payloadJson,
        'status': status.value,
        'retry_count': retryCount,
        'last_error': lastError,
        'created_at': ModelCodec.toUtcIso(createdAt),
        'updated_at': ModelCodec.toUtcIso(updatedAt),
      };

  factory SyncQueueItem.fromMap(Map<String, Object?> map) {
    return SyncQueueItem(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      entityType: map['entity_type']! as String,
      entityId: map['entity_id']! as String,
      operationType: SyncOperationType.fromString(map['operation_type'] as String?),
      payloadJson: map['payload_json'] as String?,
      status: SyncStatus.fromString(map['status'] as String?),
      retryCount: (map['retry_count'] as int?) ?? 0,
      lastError: map['last_error'] as String?,
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}
