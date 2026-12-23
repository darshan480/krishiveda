import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../errors/database_exceptions.dart';
import '../services/database_service.dart';
import 'database_constants.dart';
import 'migrations/database_migrator.dart';

/// Singleton SQLite database service with foreign-key enforcement, migration
/// hooks, transaction support, and testability via optional factory/path
/// injection.
class SqliteDatabaseService implements DatabaseService {
  SqliteDatabaseService._([
    this._databaseFactoryOverride,
    this._databasePathOverride,
  ]);

  /// Global singleton instance for application runtime.
  static final SqliteDatabaseService instance = SqliteDatabaseService._();

  /// Creates an isolated instance for automated tests (e.g. `sqflite_common_ffi`
  /// with `inMemoryDatabasePath` or temporary file paths).
  factory SqliteDatabaseService.forTesting({
    required DatabaseFactory databaseFactory,
    String? databasePath,
  }) {
    return SqliteDatabaseService._(
      databaseFactory,
      databasePath ?? inMemoryDatabasePath,
    );
  }

  final DatabaseFactory? _databaseFactoryOverride;
  final String? _databasePathOverride;

  Database? _database;
  Future<Database>? _openingFuture;

  @override
  String get databaseName => DatabaseConstants.databaseName;

  @override
  int get schemaVersion => DatabaseConstants.schemaVersion;

  @override
  bool get isInitialized => _database != null && _database!.isOpen;

  @override
  Future<void> initialize() async {
    await database;
  }

  @override
  Future<Database> get database async {
    final Database? existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }

    if (_openingFuture != null) {
      return _openingFuture!;
    }

    _openingFuture = _openInternal();
    try {
      final Database opened = await _openingFuture!;
      _database = opened;
      return opened;
    } finally {
      _openingFuture = null;
    }
  }

  Future<Database> _openInternal() async {
    try {
      final String dbPath = await _resolveDatabasePath();
      final OpenDatabaseOptions options = OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: DatabaseMigrator.onConfigure,
        onCreate: DatabaseMigrator.onCreate,
        onUpgrade: DatabaseMigrator.onUpgrade,
        onOpen: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      );

      final DatabaseFactory? factoryOverride = _databaseFactoryOverride;
      if (factoryOverride != null) {
        return await factoryOverride.openDatabase(dbPath, options: options);
      }

      return await openDatabase(
        dbPath,
        version: options.version,
        onConfigure: options.onConfigure,
        onCreate: options.onCreate,
        onUpgrade: options.onUpgrade,
        onOpen: options.onOpen,
      );
    } catch (error) {
      throw AppDatabaseException(
        'Failed to initialize local SQLite database.',
        cause: error,
      );
    }
  }

  Future<String> _resolveDatabasePath() async {
    if (_databasePathOverride != null) {
      return _databasePathOverride;
    }

    final Directory documentsDir = await getApplicationDocumentsDirectory();
    return p.join(documentsDir.path, databaseName);
  }

  @override
  Future<T> runInTransaction<T>(
    Future<T> Function(Transaction txn) action,
  ) async {
    final Database db = await database;
    try {
      return await db.transaction(action);
    } catch (error) {
      if (error is AppDatabaseException || error is ValidationException) {
        rethrow;
      }
      throw AppDatabaseException(
        'SQLite transaction failed and was rolled back.',
        cause: error,
      );
    }
  }

  @override
  Future<void> close() async {
    final Database? db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
