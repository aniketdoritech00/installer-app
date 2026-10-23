import 'package:di_cqur/core/preferences/passcode_prefs.dart';
import 'package:di_cqur/core/preferences/save_protection_mode.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/create_site_model.dart';

class SiteRepository {
  SiteRepository();

  Future<SiteMasterModel?> getById(int id) async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'site_master',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return SiteMasterModel.fromMap(maps.first);
    }
    return null;
  }

  Future<List<SiteMasterModel>> getAll() async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query('site_master', orderBy: 'created_at DESC');
    return maps.map((e) => SiteMasterModel.fromMap(e)).toList();
  }

  Future<List<SiteMasterModel>> getActiveSites() async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      'site_master',
      where: 'is_enable = ?',
      whereArgs: [1],
      orderBy: 'created_at DESC',
    );

    return maps.map((e) => SiteMasterModel.fromMap(e)).toList();
  }

  Future<String?> getSiteNameBySim(String sim) async {
    // 1. Try matching using normalized phone logic
    final site = await getSiteByPhone(sim);
    if (site != null && site.siteName.trim().isNotEmpty) {
      return site.siteName.trim();
    }

    // 2. Exact match fallback
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'site_master',
      where: 'sim_number = ?',
      whereArgs: [sim],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      final name = maps.first['site_name'] as String?;
      if (name != null && name.trim().isNotEmpty) {
        return name.trim();
      }
    }

    // 3. Fallback: if only 1 site exists in the database, return its name
    try {
      final allSites = await getAll();
      if (allSites.length == 1 && allSites.first.siteName.trim().isNotEmpty) {
        return allSites.first.siteName.trim();
      }
    } catch (_) {}

    return null;
  }

  static Future<String?> getDeviceNameByPhone(String phone) async {
    return await SiteRepository().getSiteNameBySim(phone);
  }

  Future<SiteMasterModel?> getSiteByPhone(String phone) async {
    final db = await AppDatabase.instance.database;
    final normalized = AppUtils.cleanPhoneNumber(phone);
    if (normalized.isEmpty) return null;

    final maps = await db.query('site_master');

    for (final map in maps) {
      final sim = AppUtils.cleanPhoneNumber(map['sim_number']?.toString());
      if (sim.isEmpty) continue;

      final normLast10 = normalized.length >= 10
          ? normalized.substring(normalized.length - 10)
          : normalized;
      final simLast10 =
          sim.length >= 10 ? sim.substring(sim.length - 10) : sim;

      if (sim == normalized ||
          normLast10 == simLast10 ||
          (normalized.length >= 10 && sim.endsWith(normalized)) ||
          (sim.length >= 10 && normalized.endsWith(sim))) {
        return SiteMasterModel.fromMap(map);
      }
    }
    return null;
  }

  Future<SiteMasterModel?> getByPhone(String phone) => getSiteByPhone(phone);

  Future<void> updateMasterPasscode({
    required String simNumber,
    required String newPasscode,
  }) async {
    final db = await AppDatabase.instance.database;
    final normalized = AppUtils.cleanPhoneNumber(simNumber);

    final maps = await db.query('site_master');

    int? targetId;
    for (final map in maps) {
      final sim = AppUtils.cleanPhoneNumber(map['sim_number']?.toString());
      if (sim == normalized) {
        targetId = map['id'] as int?;
        break;
      }
    }

    if (targetId == null) {
      debugPrint("❌ Site not found for SIM: $simNumber");
      return;
    }

    await db.update(
      'site_master',
      {'panel_pin': newPasscode},
      where: 'id = ?',
      whereArgs: [targetId],
    );

    debugPrint("✅ Updated panelPin in DB for SIM $simNumber to $newPasscode");
  }

  Future<void> updatePanelPinBySim(String simNumber, String pin) =>
      updateMasterPasscode(simNumber: simNumber, newPasscode: pin);

  Future<void> updateProtectionMode(String simNumber, String mode) async {
    final db = await AppDatabase.instance.database;
    final normalized = AppUtils.cleanPhoneNumber(simNumber);
    final maps = await db.query('site_master');
    for (final map in maps) {
      if (AppUtils.cleanPhoneNumber(map['sim_number']?.toString()) == normalized) {
        await db.update('site_master', {'protection_mode': mode}, where: 'id = ?', whereArgs: [map['id']]);
        break;
      }
    }
  }

  Future<void> updateDeviceStatus(String simNumber, int isEnable) async {
    final db = await AppDatabase.instance.database;
    final normalized = AppUtils.cleanPhoneNumber(simNumber);
    final maps = await db.query('site_master');
    for (final map in maps) {
      if (AppUtils.cleanPhoneNumber(map['sim_number']?.toString()) == normalized) {
        await db.update('site_master', {'is_enable': isEnable}, where: 'id = ?', whereArgs: [map['id']]);
        break;
      }
    }
  }

  Future<void> updateNumberOfZone(int siteId, String numberOfZone) async {
    final db = await AppDatabase.instance.database;
    await db.update(
      'site_master',
      {'number_of_zone': numberOfZone},
      where: 'id = ?',
      whereArgs: [siteId],
    );
  }

  Future<void> updateZoneCount(int siteId, String count) =>
      updateNumberOfZone(siteId, count);

  Future<void> insert(SiteMasterModel site) async {
    final db = await AppDatabase.instance.database;
    await db.insert('site_master', site.toMap());
  }

  Future<String> update(SiteMasterModel site) async {
    final db = await AppDatabase.instance.database;
    if (site.id != null) {
      await db.update('site_master', site.toMap(), where: 'id = ?', whereArgs: [site.id]);
      return site.id.toString();
    }
    return '';
  }

  Future<void> purgeAllSiteData(int siteId, {String? optionalSim}) async {
    final db = await AppDatabase.instance.database;
    try {
      final site = await getById(siteId);
      final rawSim = (site?.simNumber != null && site!.simNumber.isNotEmpty)
          ? site.simNumber
          : (optionalSim ?? '');

      final cleanSim = AppUtils.cleanPhoneNumber(rawSim);
      final last10 = cleanSim.length >= 10
          ? cleanSim.substring(cleanSim.length - 10)
          : cleanSim;

      debugPrint(
        "🧹 [PurgeSiteData] Starting full purge for siteId=$siteId, rawSim=$rawSim, last10=$last10",
      );

      // Helper for safe individual table deletes
      Future<void> safeDelete(String table, String where, List<dynamic> args) async {
        try {
          final count = await db.delete(table, where: where, whereArgs: args);
          debugPrint("   ├─ Deleted $count rows from $table");
        } catch (e) {
          debugPrint("   ├─ [Skip/Notice] $table purge: $e");
        }
      }

      // 1. Delete from zone_master & zone_property_config & zone_status
      await safeDelete('zone_master', 'site_id = ?', [siteId]);
      await safeDelete('zone_property_config', 'site_id = ?', [siteId]);
      await safeDelete('zone_status', 'site_id = ?', [siteId]);

      // 2. Delete from panel_users & panel_code_window_map & pannel_users
      await safeDelete('panel_users', 'site_id = ?', [siteId]);
      await safeDelete('pannel_users', 'site_id = ?', [siteId]);
      await safeDelete('panel_code_window_map', 'site_id = ?', [siteId]);

      // 3. Delete from dial_counts
      await safeDelete('dial_counts', 'site_id = ?', [siteId]);
      await safeDelete('dial_count_settings', 'site_id = ?', [siteId]);

      if (last10.isNotEmpty) {
        // 4. Delete from alerts (alerts table)
        await safeDelete(
          'alerts',
          'phoneNumber LIKE ? OR phoneNumber LIKE ? OR phoneNumber = ?',
          ['%$last10%', '%$cleanSim%', rawSim],
        );
        await safeDelete(
          'alarm_trigger',
          'phoneNumber LIKE ? OR phoneNumber LIKE ? OR phoneNumber = ?',
          ['%$last10%', '%$cleanSim%', rawSim],
        );

        // 5. Delete from device_status
        await safeDelete(
          'device_status',
          'phone_no LIKE ? OR phone_no LIKE ? OR phone_no = ?',
          ['%$last10%', '%$cleanSim%', rawSim],
        );

        // 6. Delete from command_logs & action_logs & user_activity_log
        await safeDelete(
          'command_logs',
          'phone_no LIKE ? OR phone_no LIKE ? OR phone_no = ?',
          ['%$last10%', '%$cleanSim%', rawSim],
        );
        await safeDelete(
          'action_logs',
          'phone_no LIKE ? OR phone_no LIKE ? OR phone_no = ?',
          ['%$last10%', '%$cleanSim%', rawSim],
        );
        await safeDelete(
          'user_activity_log',
          'phone_no LIKE ? OR phone_no LIKE ? OR phone_no = ?',
          ['%$last10%', '%$cleanSim%', rawSim],
        );

        // 7. Delete from sim_detail
        await safeDelete(
          'sim_detail',
          'sim_number LIKE ? OR sim_number LIKE ? OR sim_number = ?',
          ['%$last10%', '%$cleanSim%', rawSim],
        );
        await safeDelete(
          'sim_details',
          'sim_number LIKE ? OR sim_number LIKE ? OR sim_number = ?',
          ['%$last10%', '%$cleanSim%', rawSim],
        );

        // 8. Delete Preferences / Saved Credentials for rawSim, cleanSim, and last10
        try {
          await PasscodeService().deletePasscode(rawSim);
          await PasscodeService().deletePasscode(cleanSim);
          await PasscodeService().deletePasscode(last10);

          await SaveProtectionMode().clearProtectionMode(rawSim);
          await SaveProtectionMode().clearProtectionMode(cleanSim);
          await SaveProtectionMode().clearProtectionMode(last10);

          final normalized = AppPreferences.normalizePhone(rawSim);
          await AppPreferences.clearSystemStatus(normalized);
          await AppPreferences.clearSystemStatus(last10);
        } catch (e) {
          debugPrint("Error purging site preferences: $e");
        }
      }

      // 9. Finally, delete from site_master
      await safeDelete('site_master', 'id = ?', [siteId]);

      debugPrint("✅ [PurgeSiteData] Successfully purged ALL site data for siteId=$siteId, sim=$rawSim");
    } catch (e, st) {
      debugPrint("❌ [PurgeSiteData] Error purging site data for siteId=$siteId: $e\n$st");
      try {
        await db.delete('site_master', where: 'id = ?', whereArgs: [siteId]);
      } catch (_) {}
    }
  }

  Future<int> delete(int id) async {
    await purgeAllSiteData(id);
    return 1;
  }
}
