import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/settings_model/zone_property_config_model.dart';

class ZonePropertyConfigRepository {
  Future<Database> get _db async => await AppDatabase.instance.database;

  Future<Map<int, ZonePropertyConfigModel>> getConfigsBySite(
      int siteId) async {
    final db = await _db;
    final rows = await db.query(
      'zone_property_config',
      where: 'site_id = ?',
      whereArgs: [siteId],
    );

    final Map<int, ZonePropertyConfigModel> result = {};
    for (final row in rows) {
      final model = ZonePropertyConfigModel.fromMap(row);
      result[model.zoneIndex] = model;
    }
    return result;
  }

  Future<void> upsertConfig(ZonePropertyConfigModel config) async {
    final db = await _db;
    await db.insert(
      'zone_property_config',
      config.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> saveAllConfigs(List<ZonePropertyConfigModel> configs) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final config in configs) {
        await txn.insert(
          'zone_property_config',
          config.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deleteConfig(int siteId, int zoneIndex) async {
    final db = await _db;
    await db.delete(
      'zone_property_config',
      where: 'site_id = ? AND zone_index = ?',
      whereArgs: [siteId, zoneIndex],
    );
  }

  Future<void> deleteAllForSite(int siteId) async {
    final db = await _db;
    await db.delete(
      'zone_property_config',
      where: 'site_id = ?',
      whereArgs: [siteId],
    );
  }
}
