import 'package:di_cqur/core/errors/exceptions.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';

abstract class ZoneLocalDataSource {
  Future<List<ZoneMasterModel>> getZonesBySiteId(int siteId);
  Future<int> insertZone(ZoneMasterModel zone);
  Future<int> updateZoneLabel(int siteId, int zoneIndex, String label);
  Future<int> updateZoneProperty(int siteId, int zoneIndex, bool isActive, bool isRfActive);
}

class ZoneLocalDataSourceImpl implements ZoneLocalDataSource {
  static const String tableName = 'zone_master';

  @override
  Future<List<ZoneMasterModel>> getZonesBySiteId(int siteId) async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(
        tableName,
        where: 'site_id = ?',
        whereArgs: [siteId],
      );
      return result.map((e) => ZoneMasterModel.fromMap(e)).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to fetch zones by site id: $e');
    }
  }

  @override
  Future<int> insertZone(ZoneMasterModel zone) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.insert(tableName, zone.toMap());
    } catch (e) {
      throw AppDatabaseException('Failed to insert zone: $e');
    }
  }

  @override
  Future<int> updateZoneLabel(int siteId, int zoneIndex, String label) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(
        tableName,
        {'zone_label': label},
        where: 'site_id = ? AND zone_index = ?',
        whereArgs: [siteId, zoneIndex],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to update zone label: $e');
    }
  }

  @override
  Future<int> updateZoneProperty(
    int siteId,
    int zoneIndex,
    bool isActive,
    bool isRfActive,
  ) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(
        tableName,
        {
          'is_active': isActive ? 1 : 0,
          'is_rf_active': isRfActive ? 1 : 0,
        },
        where: 'site_id = ? AND zone_index = ?',
        whereArgs: [siteId, zoneIndex],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to update zone property: $e');
    }
  }
}
