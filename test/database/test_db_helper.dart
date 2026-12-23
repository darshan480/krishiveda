import 'dart:io';

import 'package:krishiveda/core/database/sqlite_database_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _ffiInitialized = false;

void ensureSqfliteFfiInitialized() {
  if (!_ffiInitialized) {
    sqfliteFfiInit();
    _ffiInitialized = true;
  }
}

Future<SqliteDatabaseService> openInMemoryTestDb() async {
  ensureSqfliteFfiInitialized();
  final SqliteDatabaseService service = SqliteDatabaseService.forTesting(
    databaseFactory: databaseFactoryFfi,
    databasePath: inMemoryDatabasePath,
  );
  await service.initialize();
  return service;
}

Future<Directory> createTempDbDir() async {
  return Directory.systemTemp.createTemp('krishiveda_db_test_');
}

Future<SqliteDatabaseService> openFileTestDb(Directory dir) async {
  ensureSqfliteFfiInitialized();
  final String dbPath = p.join(dir.path, 'krishiveda_test.db');
  final SqliteDatabaseService service = SqliteDatabaseService.forTesting(
    databaseFactory: databaseFactoryFfi,
    databasePath: dbPath,
  );
  await service.initialize();
  return service;
}
