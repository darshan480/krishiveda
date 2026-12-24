import 'package:sqflite/sqflite.dart';

import '../../core/database/database_constants.dart';
import '../../core/services/database_service.dart';
import '../models/supporting_models.dart';

/// Local SQLite weather cache repository storing fetched forecasts with
/// explicit expiration timestamps (`expires_at`).
class SqliteWeatherCacheRepository {
  const SqliteWeatherCacheRepository(this.databaseService);

  final DatabaseService databaseService;

  Future<void> saveCache(WeatherCache cache) async {
    final Database db = await databaseService.database;
    final String nowIso = DateTime.now().toUtc().toIso8601String();
    await db.insert(
      DbTables.weatherCache,
      <String, Object?>{
        'id': cache.id,
        'farm_id': cache.farmId,
        'location_key': cache.locationKey,
        'temperature_c': cache.temperatureC,
        'humidity_pct': cache.humidityPct,
        'rainfall_mm': cache.rainfallMm,
        'forecast_json': cache.forecastJson,
        'fetched_at': cache.fetchedAt.toIso8601String(),
        'expires_at': cache.expiresAt.toIso8601String(),
        'is_demo_data': cache.isDemoData ? 1 : 0,
        'owner_id': cache.ownerId,
        'created_at': nowIso,
        'updated_at': nowIso,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<WeatherCache?> getLatestForFarm({
    required String ownerId,
    String? farmId,
  }) async {
    final Database db = await databaseService.database;
    final List<String> where = <String>['owner_id = ?'];
    final List<Object?> args = <Object?>[ownerId];
    if (farmId != null) {
      where.add('farm_id = ?');
      args.add(farmId);
    }
    final List<Map<String, Object?>> rows = await db.query(
      DbTables.weatherCache,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'fetched_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return WeatherCache.fromMap(rows.first);
  }
}
