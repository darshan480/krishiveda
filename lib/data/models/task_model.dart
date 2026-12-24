import 'base_entity.dart';

/// Priority levels for daily farm operations.
enum TaskPriority {
  low('low'),
  medium('medium'),
  high('high'),
  urgent('urgent');

  const TaskPriority(this.value);
  final String value;

  static TaskPriority fromString(String? raw) => TaskPriority.values.firstWhere(
        (TaskPriority p) => p.value == raw,
        orElse: () => TaskPriority.medium,
      );
}

/// Lifecycle states for farming tasks.
enum TaskStatus {
  pending('pending'),
  inProgress('in_progress'),
  completed('completed'),
  rescheduled('rescheduled'),
  cancelled('cancelled');

  const TaskStatus(this.value);
  final String value;

  static TaskStatus fromString(String? raw) => TaskStatus.values.firstWhere(
        (TaskStatus s) => s.value == raw,
        orElse: () => TaskStatus.pending,
      );
}

/// Personalized daily farming operation bound to a farm and optional plot/crop.
class FarmingTask extends SyncableEntity {
  FarmingTask({
    super.id,
    required super.ownerId,
    required this.farmId,
    this.plotId,
    this.cropRecordId,
    required this.title,
    this.description,
    this.category = 'general',
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.pending,
    required DateTime dueAt,
    DateTime? completedAt,
    this.assignedWorkerId,
    this.isAgentSuggested = false,
    this.isArchived = false,
    super.syncStatus,
    super.lastSyncedAt,
    super.version,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
  })  : dueAt = dueAt.toUtc(),
        completedAt = completedAt?.toUtc();

  final String farmId;
  final String? plotId;
  final String? cropRecordId;
  final String title;
  final String? description;
  final String category;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime dueAt;
  final DateTime? completedAt;
  final String? assignedWorkerId;
  final bool isAgentSuggested;
  final bool isArchived;

  @override
  void validate() {
    validateCommon();
    ModelCodec.requireUuid(farmId, 'farmId');
    ModelCodec.requireNonEmpty(title, 'title');
    ModelCodec.requireNonEmpty(category, 'category');
  }

  FarmingTask copyWith({
    String? title,
    String? description,
    String? category,
    TaskPriority? priority,
    TaskStatus? status,
    DateTime? dueAt,
    DateTime? completedAt,
    String? assignedWorkerId,
    bool? isAgentSuggested,
    bool? isArchived,
    SyncStatus? syncStatus,
    DateTime? lastSyncedAt,
    int? version,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return FarmingTask(
      id: id,
      ownerId: ownerId,
      farmId: farmId,
      plotId: plotId,
      cropRecordId: cropRecordId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      dueAt: dueAt ?? this.dueAt,
      completedAt: completedAt ?? this.completedAt,
      assignedWorkerId: assignedWorkerId ?? this.assignedWorkerId,
      isAgentSuggested: isAgentSuggested ?? this.isAgentSuggested,
      isArchived: isArchived ?? this.isArchived,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      version: version ?? this.version,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        ...syncColumnsToMap(),
        'farm_id': farmId,
        'plot_id': plotId,
        'crop_record_id': cropRecordId,
        'title': title.trim(),
        'description': description?.trim(),
        'category': category.trim(),
        'priority': priority.value,
        'status': status.value,
        'due_at': ModelCodec.toUtcIso(dueAt),
        'completed_at': ModelCodec.toNullableUtcIso(completedAt),
        'assigned_worker_id': assignedWorkerId,
        'is_agent_suggested': ModelCodec.boolToInt(isAgentSuggested),
        'is_archived': ModelCodec.boolToInt(isArchived),
      };

  factory FarmingTask.fromMap(Map<String, Object?> map) {
    return FarmingTask(
      id: map['id']! as String,
      ownerId: map['owner_id']! as String,
      farmId: map['farm_id']! as String,
      plotId: map['plot_id'] as String?,
      cropRecordId: map['crop_record_id'] as String?,
      title: map['title']! as String,
      description: map['description'] as String?,
      category: (map['category'] as String?) ?? 'general',
      priority: TaskPriority.fromString(map['priority'] as String?),
      status: TaskStatus.fromString(map['status'] as String?),
      dueAt: ModelCodec.parseUtc(map['due_at']),
      completedAt: ModelCodec.parseNullableUtc(map['completed_at']),
      assignedWorkerId: map['assigned_worker_id'] as String?,
      isAgentSuggested: ModelCodec.intToBool(map['is_agent_suggested']),
      isArchived: ModelCodec.intToBool(map['is_archived']),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String?),
      lastSyncedAt: ModelCodec.parseNullableUtc(map['last_synced_at']),
      version: (map['version'] as int?) ?? 1,
      isDeleted: ModelCodec.intToBool(map['is_deleted']),
      createdAt: ModelCodec.parseUtc(map['created_at']),
      updatedAt: ModelCodec.parseUtc(map['updated_at']),
    );
  }
}
