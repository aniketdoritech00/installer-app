import 'package:sqflite/sqflite.dart';
import '../db/db_helper/helper.dart';
import '../db/db_model/settings_model/zone_property_config_model.dart';

// Adjust this import to wherever your DB instance helper lives,
// e.g. the same place ZoneMasterRepository gets its Database from.
import '../db/database_helper.dart';

class ZonePropertyConfigRepository {
  Future<Database> get _db async => await AppDatabase.instance.database;

  /// Loads all zone property configs for a site, keyed by zoneIndex
  /// for fast lookup in the UI.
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

  /// Upserts a single zone's config (insert if missing, update if exists).
  /// Uses the UNIQUE(site_id, zone_index) constraint via
  /// ConflictAlgorithm.replace — note: replace re-inserts the row, so
  /// any columns not passed in [config] will be overwritten with their
  /// values in [config] (including nulls). Always pass the full merged
  /// model (use copyWith from the existing config) when updating a
  /// single field.
  Future<void> upsertConfig(ZonePropertyConfigModel config) async {
    final db = await _db;
    await db.insert(
      'zone_property_config',
      config.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Saves a full batch of zone configs in one transaction —
  /// use this when submitting the whole Zone Property Setting page.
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