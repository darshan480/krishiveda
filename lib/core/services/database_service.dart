import 'package:sqflite/sqflite.dart';

/// Contract for local SQLite storage lifecycle, transactions, and readiness.
abstract interface class DatabaseService {
  /// Logical database file name used on Android local storage.
  String get databaseName;

  /// Schema version for incremental local migrations.
  int get schemaVersion;

  /// Returns true once the local database is open and initialized.
  bool get isInitialized;

  /// Initializes the local database connection and prepares all tables.
  Future<void> initialize();

  /// Returns the active [Database] instance, initializing lazily if needed.
  Future<Database> get database;

  /// Executes [action] inside an atomic SQLite transaction.
  Future<T> runInTransaction<T>(Future<T> Function(Transaction txn) action);

  /// Releases open database handles cleanly.
  Future<void> close();
}
