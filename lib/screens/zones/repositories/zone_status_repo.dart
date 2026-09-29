import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/settings_model/zone_status_check.dart';

class ZoneStatusRepository {
  ZoneStatusRepository();

  Future<int> insertZone(ZoneSetting zone) async {
    final Database db= await AppDatabase.instance.database;
    return await db.insert(
      'zone_status',
      zone.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ZoneSetting>> getZones(String simNumber) async {
    final Database db= await AppDatabase.instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'zone_status',
      where: 'sim_number = ?',
      whereArgs: [simNumber],
      orderBy: 'zone_index ASC',
    );

    return maps.map((e) => ZoneSetting.fromMap(e)).toList();
  }

  Future<int> updateZoneStatus({
    required String simNumber,
    required int zoneIndex,
    required bool enabled,
  }) async {
    final Database db= await AppDatabase.instance.database;
    return await db.update(
      'zone_status',
      {'enabled': enabled ? 1 : 0},
      where: 'sim_number = ? AND zone_index = ?',
      whereArgs: [simNumber, zoneIndex],
    );
  }

  Future<int> updateZone(ZoneSetting zone) async {
    final Database db= await AppDatabase.instance.database;
    return await db.update(
      'zone_status',
      zone.toMap(),
      where: 'sim_number = ? AND zone_index = ?',
      whereArgs: [zone.simNumber, zone.index],
    );
  }
}
