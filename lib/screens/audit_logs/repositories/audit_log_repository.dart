import 'package:di_cqur/data/models/audit_log_model.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/domain/entities/audit_log_entity.dart';
import 'package:di_cqur/domain/repositories/audit_log_repository.dart';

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
typedef AuditLogRepository = LocalAuditLogRepository;

class AuditLogRepositoryImpl implements IAuditLogRepository {
  final AuditLogRepository localRepo;

  AuditLogRepositoryImpl(this.localRepo);

  AuditLogEntity _toEntity(AuditLogModel model) {
    return AuditLogEntity(
      id: model.id,
      timestamp: model.timestamp,
      siteId: model.siteId,
      siteName: model.siteName,
      userId: model.userId,
      userName: model.userName,
      smsCommandText: model.smsCommandText,
      smsResponseText: model.smsResponseText,
      commandStatus: model.commandStatus,
      action: model.action,
      remark: model.remark,
    );
  }

  AuditLogModel _toModel(AuditLogEntity entity) {
    return AuditLogModel(
      id: entity.id,
      timestamp: entity.timestamp,
      siteId: entity.siteId,
      siteName: entity.siteName,
      userId: entity.userId,
      userName: entity.userName,
      smsCommandText: entity.smsCommandText,
      smsResponseText: entity.smsResponseText,
      commandStatus: entity.commandStatus,
      action: entity.action,
      remark: entity.remark,
    );
  }

  @override
  Future<List<AuditLogEntity>> getAllLogs() async {
    final models = await localRepo.getAllLogs();
    return models.map(_toEntity).toList();
  }

  @override
  Future<int> insertLog(AuditLogEntity log) async {
    await localRepo.insertLog(_toModel(log));
    return 1;
  }

  @override
  Future<void> clearLogs() async {
    await localRepo.clearLogs();
  }
}
