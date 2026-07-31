import 'package:di_cqur/repository/zone_label_repo.dart';
import 'package:flutter/material.dart';

import '../db/db_helper/helper.dart';
import '../db/db_model/create_site_model.dart';
import '../utils/normalize_phone_number.dart';

class SiteRepository {
  static const String tableName = 'site_master';

  Future<int> updatePanelPinBySim(String simNumber, String panelPin) async {
    final db = await AppDatabase.instance.database;

    return await db.update(
      tableName,
      {'panel_pin': panelPin},
      where: 'sim_number = ?',
      whereArgs: [simNumber],
    );
  }

  Future<int> updateDeviceStatus(String simNumber, int isEnable) async {
    final db = await AppDatabase.instance.database;

    return await db.update(
      tableName,
      {'is_enable': isEnable},
      where: 'sim_number = ?',
      whereArgs: [simNumber],
    );
  }

  Future<int> updateProtectionMode(
    String simNumber,
    String protectionMode,
  ) async {
    final db = await AppDatabase.instance.database;

    return await db.update(
      tableName,
      {'sms_protocol_type': protectionMode},
      where: 'sim_number = ?',
      whereArgs: [simNumber],
    );
  }

  /// Insert site
  // Future<int> insert(SiteMasterModel site) async {
  //   final db = await AppDatabase.instance.database;
  //   return await db.insert(tableName, site.toMap());
  // }
  Future<int> insert(SiteMasterModel site) async {
    final db = await AppDatabase.instance.database;

    debugPrint(" Site Insert START");

    try {
      // Log incoming model
      debugPrint("Incoming Site Model: ${site.toMap()}");

      final siteMap = site.toMap();

      //  Validate before insert
      if (siteMap.isEmpty) {
        debugPrint(" Site map is empty. Aborting insert.");
        return -1;
      }

      final siteId = await db.insert(tableName, siteMap);

      debugPrint("Site inserted successfully");
      debugPrint("Generated siteId: $siteId");

      //  Extract zone count safely
      final zoneCount = int.tryParse(site.numberOfZone.toString()) ?? 0;

      debugPrint(" Zone Count from Site: $zoneCount");

      // Insert zones if available
      if (zoneCount > 0) {
        debugPrint("Calling insertAllZones...");

        await ZoneService().insertAllZones(
          siteId: siteId,
          zoneCount: zoneCount,
        );

        debugPrint("Zones inserted for siteId: $siteId");
      } else {
        debugPrint("No zones to insert (zoneCount = 0)");
      }

      debugPrint(" Site Insert END");

      return siteId;
    } catch (e, stack) {
      debugPrint(" ERROR in Site insert");
      debugPrint("Error: $e");
      debugPrint(" Stack: $stack");
      return -1;
    }
  }
  // Future<int> insert(SiteMasterModel site) async {
  //   final db = await AppDatabase.instance.database;
  //
  //   final siteId = await db.insert(tableName, site.toMap());
  //
  //   debugPrint("Site inserted with id: $siteId");
  //
  //   //  Get zone count from site
  //   final zoneCount = int.tryParse(site.numberOfZone.toString()) ?? 0;
  //
  //   if (zoneCount > 0) {
  //     await ZoneService().insertAllZones(
  //       siteId: siteId,
  //       zoneCount: zoneCount,
  //     );
  //   }
  //
  //   return siteId;
  // }

  /// Fetch all sites
  Future<List<SiteMasterModel>> getAll() async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(tableName, orderBy: 'created_at DESC');

    print('Raw DB Response: $result');

    return result.map((e) {
      print('Row before parsing: $e');
      return SiteMasterModel.fromMap(e);
    }).toList();
  }
  // Future<List<SiteMasterModel>> getAll() async {
  //   final db = await AppDatabase.instance.database;
  //
  //   final result = await db.query(tableName, orderBy: 'created_at DESC');
  //   return result.map((e) => SiteMasterModel.fromMap(e)).toList();
  // }

  /// Get site by id
  Future<SiteMasterModel?> getById(int id) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return SiteMasterModel.fromMap(result.first);
  }
  // Future<SiteMasterModel?> getByPhone(String phone) async {
  //   final db = await AppDatabase.instance.database;
  //
  //   final result = await db.query(
  //     tableName,
  //     where: 'sim_number = ?',
  //     whereArgs: [phone],
  //     limit: 1,
  //   );
  //
  //   if (result.isEmpty) return null;
  //   return SiteMasterModel.fromMap(result.first);
  // }

  Future<SiteMasterModel?> getByPhone(String phone) async {
    debugPrint("Site get by phone start with $phone");
    final normalizedInput = normalizePhone(phone);

    var data = await getSingleByField(
      table: tableName,
      column: 'sim_number',
      value: phone,
    );

    if (data == null && normalizedInput.isNotEmpty && normalizedInput != phone) {
      data = await getSingleByField(
        table: tableName,
        column: 'sim_number',
        value: normalizedInput,
      );
    }

    if (data == null) {
      final db = await AppDatabase.instance.database;
      final allSites = await db.query(tableName);
      for (final row in allSites) {
        final sim = row['sim_number']?.toString() ?? '';
        if (normalizePhone(sim) == normalizedInput) {
          data = row;
          break;
        }
      }
    }

    debugPrint("Query Result = $data");

    if (data == null || data.isEmpty) {
      debugPrint("No site found (null result)");
      return null;
    }

    return SiteMasterModel.fromMap(data);
  }
  // Future<SiteMasterModel?> getByPhone(String phone) async {
  //   debugPrint(" Site get by phone start with $phone");
  //   final data = await getSingleByField(
  //     table: tableName,
  //     column: 'sim_number',
  //     value: phone,
  //   );
  //   debugPrint("Query Result Count = ${data?.length}");
  //   debugPrint("Query Result = $data");
  //
  //   if (data!.isEmpty) {
  //     return null;
  //   }
  //   // debugPrint(" Site get by phone start ${data.toString()}");
  //   // if (data == null) return null;
  //   // debugPrint(" Site get by phone END ");
  //   return SiteMasterModel.fromMap(data);
  // }

  //Future<SiteMasterModel?> getByPhone(String phone) async {
  //   final data = await getSingleByField(
  //     table: tableName,
  //     column: 'id',
  //     value: phone,
  //   );
  //
  //   if (data == null) return null;
  //
  //   return SiteMasterModel.fromMap(data);
  // }
  // Future<SiteMasterModel?> getByPhone(String phone) async {
  //   print("[SiteRepo] getByPhone() called with phone: $phone");
  //
  //   final db = await AppDatabase.instance.database;
  //   print("[SiteRepo] Database instance obtained");
  //
  //   final result = await db.query(
  //     tableName,
  //     where: 'sim_number = ?',
  //     whereArgs: [phone],
  //     limit: 1,
  //   );
  //
  //   print("📊 [SiteRepo] Query executed on table: $tableName");
  //   print("📊 [SiteRepo] Raw result: $result");
  //
  //   if (result.isEmpty) {
  //     print("❌ [SiteRepo] No site found for phone: $phone");
  //     return null;
  //   }
  //
  //   final site = SiteMasterModel.fromMap(result.first);
  //   print("✅ [SiteRepo] Site found: ${site.toString()}");
  //
  //   return site;
  // }
  static Future<Map<String, dynamic>?> getSingleByField({
    required String table,
    required String column,
    required dynamic value,
  }) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      table,
      where: '$column = ?',
      whereArgs: [value],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return result.first;
  }

  static Future<String?> getDeviceNameByPhone(String phone) async {
    final simNumber = normalizePhone(phone);
    final data = await getSingleByField(
      table: tableName,
      column: 'sim_number',
      value: simNumber,
    );

    if (data == null) return null;

    return data['site_name']; // 👈 device name
  }

  // static Future<String?> getDeviceNameByPhone(String phone) async {
  //   print("🔍 [getDeviceNameByPhone] Called with phone: $phone");
  //
  //   final data = await getSingleByField(
  //     table: tableName,
  //     column: 'sim_number',
  //     value: phone,
  //   );
  //
  //   print("📊 [getDeviceNameByPhone] Raw DB data: $data");
  //
  //   if (data == null) {
  //     print("❌ [getDeviceNameByPhone] No record found for phone: $phone");
  //     return null;
  //   }
  //
  //   final deviceName = data['site_name'];
  //
  //   print("✅ [getDeviceNameByPhone] Device Name: $deviceName");
  //
  //   return deviceName;
  // }
  /// Update site
  Future<String> update(SiteMasterModel site) async {
    debugPrint("===== UPDATE SITE START =====");
    debugPrint("Incoming Site ID: ${site.id}");
    debugPrint("Incoming Site Data: ${site.toMap()}");

    try {
      debugPrint("Opening database...");
      final db = await AppDatabase.instance.database;
      debugPrint("Database opened successfully");

      debugPrint("Running db.update on table: $tableName");

      final id = await db.update(
        tableName,
        site.toMap(),
        where: 'id = ?',
        whereArgs: [site.id],
      );

      debugPrint("Rows affected: $id");
      debugPrint("===== UPDATE SITE SUCCESS =====");

      return id.toString();
    } catch (e, stackTrace) {
      debugPrint("===== UPDATE SITE ERROR =====");
      debugPrint("Error: $e");
      debugPrint("StackTrace: $stackTrace");
      rethrow;
    }
  }
  // Future<String> update(SiteMasterModel site) async {
  //   final db = await AppDatabase.instance.database;
  //
  //   final id = await db.update(
  //     tableName,
  //     site.toMap(),
  //     where: 'id = ?',
  //     whereArgs: [site.id],
  //   );
  //   return id.toString();
  // }

  /// Delete site
  Future<void> delete(int id) async {
    final db = await AppDatabase.instance.database;

    await db.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }
}
