import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';

class ZoneService {
  static const String tableName = 'zone_master';

  Future<void> insertAllZones({
    required int siteId,
    required int zoneCount,
  }) async {
    final db = await AppDatabase.instance.database;

    debugPrint("insertAllZones START");
    debugPrint("siteId: $siteId, zoneCount: $zoneCount");

    // Clean up any zones beyond the new zone count
    await deleteZonesBeyondIndex(siteId, zoneCount);

    final batch = db.batch();

    try {
      for (int i = 1; i <= zoneCount; i++) {
        final zone = ZoneMasterModel(
          siteId: siteId,
          zoneIndex: i,
          zoneName: 'Zone $i',
          zoneLabel: null,
          isActive: true,
        );

        final map = zone.toMap();

        debugPrint("Inserting Zone: $map");

        batch.insert(
          tableName,
          map,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      final result = await batch.commit();

      debugPrint("Batch Insert Success");
      debugPrint("Result: $result");
      debugPrint("Inserted $zoneCount zones for siteId: $siteId");
    } catch (e, stack) {
      debugPrint("ERROR in insertAllZones");
      debugPrint("Error: $e");
      debugPrint("Stack: $stack");
    }
  }

  Future<int> deleteZonesBeyondIndex(int siteId, int maxIndex) async {
    try {
      final db = await AppDatabase.instance.database;
      final count = await db.delete(
        tableName,
        where: 'site_id = ? AND zone_index > ?',
        whereArgs: [siteId, maxIndex],
      );
      if (count > 0) {
        debugPrint("🗑️ [ZoneService] Deleted $count excess zones beyond index $maxIndex for site $siteId");
      }
      return count;
    } catch (e) {
      debugPrint("❌ [ZoneService] Error deleting zones beyond index $maxIndex: $e");
      return 0;
    }
  }

  Future<int> deleteZonesNotInIndices(int siteId, List<int> validIndices) async {
    if (validIndices.isEmpty) return 0;
    try {
      final db = await AppDatabase.instance.database;
      final placeholders = List.filled(validIndices.length, '?').join(',');
      final count = await db.delete(
        tableName,
        where: 'site_id = ? AND zone_index NOT IN ($placeholders)',
        whereArgs: [siteId, ...validIndices],
      );
      if (count > 0) {
        debugPrint("🗑️ [ZoneService] Deleted $count excess zones not in $validIndices for site $siteId");
      }
      return count;
    } catch (e) {
      debugPrint("❌ [ZoneService] Error deleting zones not in indices: $e");
      return 0;
    }
  }

  Future<List<ZoneMasterModel>> getAllZonesByUser(String userId) async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      tableName,
      where: 'user_id = ?',
      whereArgs: [userId],
    );

    return result.map((row) => ZoneMasterModel.fromMap(row)).toList();
  }

  Future<List<ZoneMasterModel>> getAllZonesBySiteId(int siteId) async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      tableName,
      where: 'site_id = ?',
      whereArgs: [siteId],
    );

    return result.map((row) => ZoneMasterModel.fromMap(row)).toList();
  }

  Future<List<ZoneMasterModel>> getZonesBySiteId(int siteId) =>
      getAllZonesBySiteId(siteId);

  Future<ZoneMasterModel?> getZoneByName({
    required String userId,
    required String zoneName,
  }) async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      tableName,
      where: 'user_id = ? AND zone_name = ?',
      whereArgs: [userId, zoneName],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return ZoneMasterModel.fromMap(result.first);
  }

  Future<void> upsertZones(List<ZoneMasterModel> zones) async {
    final db = await AppDatabase.instance.database;

    for (var zone in zones) {
      try {
        if (zone.id != null) {
          await db.update(
            tableName,
            zone.toMap(),
            where: 'id = ?',
            whereArgs: [zone.id],
          );
        } else {
          final existing = await db.query(
            tableName,
            columns: ['id'],
            where: 'site_id = ? AND zone_index = ?',
            whereArgs: [zone.siteId, zone.zoneIndex],
            limit: 1,
          );

          if (existing.isNotEmpty) {
            final existingId = existing.first['id'] as int;
            await db.update(
              tableName,
              zone.toMap(),
              where: 'id = ?',
              whereArgs: [existingId],
            );
          } else {
            await db.insert(
              tableName,
              zone.toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      } catch (e) {
        debugPrint("Error upserting zone index ${zone.zoneIndex}: $e");
      }
    }
  }

  Future<ZoneMasterModel> upsertZone(ZoneMasterModel model) async {
    final db = await AppDatabase.instance.database;
    await db.insert(
      tableName,
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return model;
  }
}
