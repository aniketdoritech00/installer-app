import 'db/db_helper/helper.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/core/errors/exceptions.dart';

abstract class SiteLocalDataSource {
  Future<List<SiteMasterModel>> getAllSites();
  Future<SiteMasterModel?> getSiteById(int id);
  Future<SiteMasterModel?> getSiteBySim(String simNumber);
  Future<int> insertSite(SiteMasterModel site);
  Future<int> updateSite(SiteMasterModel site);
  Future<int> deleteSite(int id);
  Future<int> updateDeviceStatus(String simNumber, int isEnable);
  Future<int> updatePanelPin(String simNumber, String pin);
  Future<int> updateProtectionMode(String simNumber, String mode);
}

class SiteLocalDataSourceImpl implements SiteLocalDataSource {
  static const String tableName = 'site_master';

  @override
  Future<List<SiteMasterModel>> getAllSites() async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(tableName, orderBy: 'created_at DESC');
      return result.map((e) => SiteMasterModel.fromMap(e)).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to fetch sites: $e');
    }
  }

  @override
  Future<SiteMasterModel?> getSiteById(int id) async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (result.isNotEmpty) {
        return SiteMasterModel.fromMap(result.first);
      }
      return null;
    } catch (e) {
      throw AppDatabaseException('Failed to fetch site by id: $e');
    }
  }

  @override
  Future<SiteMasterModel?> getSiteBySim(String simNumber) async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(
        tableName,
        where: 'sim_number = ?',
        whereArgs: [simNumber],
        limit: 1,
      );
      if (result.isNotEmpty) {
        return SiteMasterModel.fromMap(result.first);
      }
      return null;
    } catch (e) {
      throw AppDatabaseException('Failed to fetch site by SIM: $e');
    }
  }

  @override
  Future<int> insertSite(SiteMasterModel site) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.insert(tableName, site.toMap());
    } catch (e) {
      throw AppDatabaseException('Failed to insert site: $e');
    }
  }

  @override
  Future<int> updateSite(SiteMasterModel site) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(
        tableName,
        site.toMap(),
        where: 'id = ?',
        whereArgs: [site.id],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to update site: $e');
    }
  }

  @override
  Future<int> deleteSite(int id) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.delete(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to delete site: $e');
    }
  }

  @override
  Future<int> updateDeviceStatus(String simNumber, int isEnable) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(
        tableName,
        {'is_enable': isEnable},
        where: 'sim_number = ?',
        whereArgs: [simNumber],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to update device status: $e');
    }
  }

  @override
  Future<int> updatePanelPin(String simNumber, String pin) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(
        tableName,
        {'panel_pin': pin},
        where: 'sim_number = ?',
        whereArgs: [simNumber],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to update panel pin: $e');
    }
  }

  @override
  Future<int> updateProtectionMode(String simNumber, String mode) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(
        tableName,
        {'protection_mode': mode},
        where: 'sim_number = ?',
        whereArgs: [simNumber],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to update protection mode: $e');
    }
  }
}
