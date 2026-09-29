import 'package:di_cqur/data/models/audit_log_model.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';

class LocalAuditLogRepository {
  static const String tableName = 'logs_audits';

  Future<void> insertLog(AuditLogModel log) async {
    final db = await AppDatabase.instance.database;
    await db.insert(tableName, log.toMap());
  }

  Future<List<AuditLogModel>> getAllLogs() async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      tableName,
      orderBy: 'timestamp DESC',
    );
    return result.map((e) => AuditLogModel.fromMap(e)).toList();
  }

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

  Future<void> clearLogs() async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
