import 'package:sqflite/sqflite.dart';

import '../db/db_helper/helper.dart';
import '../db/db_model/settings_model/zone_status_check.dart';

class ZoneStatusRepository {


  ZoneStatusRepository();

  // INSERT or REPLACE
  Future<int> insertZone(ZoneSetting zone) async {
    final Database db= await AppDatabase.instance.database;
    return await db.insert(
      'zone_status',
      zone.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // GET all zones for a SIM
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

  // UPDATE zone enabled status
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

  // UPDATE full zone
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
