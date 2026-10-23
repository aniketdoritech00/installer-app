import '../entities/audit_log_entity.dart';

abstract class IAuditLogRepository {
  Future<List<AuditLogEntity>> getAllLogs();
  Future<int> insertLog(AuditLogEntity log);
  Future<void> clearLogs();
}
