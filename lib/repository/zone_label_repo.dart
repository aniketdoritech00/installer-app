import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../db/db_helper/helper.dart';
import '../db/db_model/settings_model/zone_master_model.dart';

class ZoneService {
  static const String tableName = 'zone_master';

  Future<void> insertAllZones({
    required int siteId,
    required int zoneCount,
  }) async {
    final db = await AppDatabase.instance.database;

    debugPrint("insertAllZones START");
    debugPrint("siteId: $siteId, zoneCount: $zoneCount");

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

  /// Fetch all zones for a user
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

  /// Fetch single zone for a user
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
          // Try to find by site_id and zone_index to avoid duplicates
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

  /// Insert / Update (user-scoped)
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
