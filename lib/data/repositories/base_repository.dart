/// Synchronization status for locally persisted records.
enum SyncState { synced, pendingUpload, staleCache }

/// Base contract for offline-first repositories backed by local SQLite and
/// optional cloud synchronization.
abstract interface class BaseRepository<T, ID> {
  /// Reads a record by identifier, preferring local storage when offline.
  Future<T?> findById(ID id);

  /// Persists or updates a record locally and queues sync when applicable.
  Future<void> save(T entity);

  /// Synchronizes pending local mutations with remote storage when available.
  Future<void> syncPending();
}
