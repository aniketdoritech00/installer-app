import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/data/models/settings_model/external_zone_model.dart';
import 'package:di_cqur/core/utils/alarm_zone_descriptor.dart';

class ZoneService {
  static const String tableName = 'zone_master';
  static const String externalTableName = 'external_zone_master';

  Future<List<ExternalZoneModel>> getExternalZonesBySiteId(int siteId) async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      externalTableName,
      where: 'site_id = ?',
      whereArgs: [siteId],
      orderBy: 'external_zone_index, zone_index',
    );
    return result.map(ExternalZoneModel.fromMap).toList();
  }

  Future<void> syncExternalZonesFromAlerts(int siteId) async {
    final db = await AppDatabase.instance.database;
    final sites = await db.query(
      'site_master',
      columns: ['sim_number'],
      where: 'id = ?',
      whereArgs: [siteId],
      limit: 1,
    );
    if (sites.isEmpty) return;

    final phoneDigits = (sites.first['sim_number']?.toString() ?? '')
        .replaceAll(RegExp(r'[^0-9]'), '');
    if (phoneDigits.isEmpty) return;
    final lastDigits = phoneDigits.length > 10
        ? phoneDigits.substring(phoneDigits.length - 10)
        : phoneDigits;

    final alerts = await db.query(
      'alerts',
      columns: ['operator', 'eventType', 'message', 'dateTime'],
      where: 'phoneNumber LIKE ? AND isAcknowledged = 1',
      whereArgs: ['%$lastDigits'],
      orderBy: 'dateTime DESC',
      limit: 500,
    );

    for (final alert in alerts.reversed) {
      final operator = alert['operator']?.toString() ?? '';
      final eventType = alert['eventType']?.toString() ?? '';
      final message = alert['message']?.toString() ?? '';
      final descriptor = AlarmZoneDescriptor.parseStoredAlert(
        operator: operator,
        eventType: eventType,
        message: message,
      );
      if (descriptor?.isExternal != true) continue;

      final savedMessage = message.replaceFirst(
        RegExp(r'^External Zone\s*\d+\s*:?\s*', caseSensitive: false),
        '',
      );
      await upsertExternalZone(
        ExternalZoneModel(
          siteId: siteId,
          externalZoneIndex: descriptor!.externalZoneIndex!,
          zoneIndex: descriptor.zoneIndex,
          zoneLabel: descriptor.label,
          zoneMessage: [
            if (eventType.isNotEmpty) eventType,
            if (savedMessage.isNotEmpty) savedMessage,
          ].join(' -> '),
          updatedAt: alert['dateTime']?.toString() ?? '',
        ),
      );
    }
    if (alerts.isNotEmpty) {
      debugPrint(
        'Synchronized external zones from ${alerts.length} saved alerts for site $siteId',
      );
    }
  }

  Future<void> upsertExternalZone(ExternalZoneModel zone) async {
    final db = await AppDatabase.instance.database;
    final zoneIndexClause = zone.zoneIndex == null
        ? 'zone_index IS NULL'
        : 'zone_index = ?';
    final whereArgs = <Object?>[zone.siteId, zone.externalZoneIndex];
    if (zone.zoneIndex != null) whereArgs.add(zone.zoneIndex);

    final existing = await db.query(
      externalTableName,
      columns: ['id'],
      where: 'site_id = ? AND external_zone_index = ? AND $zoneIndexClause',
      whereArgs: whereArgs,
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert(externalTableName, zone.toMap());
      return;
    }

    await db.update(
      externalTableName,
      zone.toMap(),
      where: 'id = ?',
      whereArgs: [existing.first['id']],
    );
  }

  Future<int> resetExternalZones(int siteId) async {
    final db = await AppDatabase.instance.database;
    return db.update(
      externalTableName,
      {
        'zone_message': '',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'site_id = ?',
      whereArgs: [siteId],
    );
  }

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

  Future<void> replaceSyncedZones({
    required int siteId,
    required List<ZoneMasterModel> zones,
    required List<int> validIndices,
  }) async {
    final db = await AppDatabase.instance.database;
    await db.transaction((txn) async {
      for (final zone in zones) {
        var id = zone.id;
        if (id == null) {
          final existing = await txn.query(
                tableName,
                columns: ['id'],
                where: 'site_id = ? AND zone_index = ?',
                whereArgs: [siteId, zone.zoneIndex],
                limit: 1,
              );
          if (existing.isNotEmpty) {
            id = existing.first['id'] as int;
          }
        }

        if (id != null) {
          final values = zone.toMap()..remove('id');
          await txn.update(
            tableName,
            values,
            where: 'id = ?',
            whereArgs: [id],
          );
        } else {
          final values = zone.toMap()..remove('id');
          await txn.insert(tableName, values);
        }
      }

      if (validIndices.isNotEmpty) {
        final placeholders = List.filled(validIndices.length, '?').join(',');
        await txn.delete(
          tableName,
          where: 'site_id = ? AND zone_index NOT IN ($placeholders)',
          whereArgs: [siteId, ...validIndices],
        );
      }
    });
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
