import 'package:di_cqur/db/db_model/audit_log_model.dart';
import 'package:sqflite/sqflite.dart';

import '../db/db_helper/helper.dart';


class AuditLogRepository {
  static const String tableName = 'logs_audits';

  /// Insert
  Future<void> insertLog(AuditLogModel log) async {
    final db = await AppDatabase.instance.database;
    await db.insert(tableName, log.toMap());
  }

  /// Fetch all (latest first)
  Future<List<AuditLogModel>> getAllLogs() async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      tableName,
      orderBy: 'timestamp DESC',
    );

    return result.map((e) => AuditLogModel.fromMap(e)).toList();
  }

  /// Filter by site
  Future<List<AuditLogModel>> getLogsBySite(int siteId) async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      tableName,
      where: 'site_id = ?',
      whereArgs: [siteId],
      orderBy: 'timestamp DESC',
    );

    return result.map((e) => AuditLogModel.fromMap(e)).toList();
  }

  /// Delete all logs (debug / logout use)
  Future<void> clearLogs() async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
