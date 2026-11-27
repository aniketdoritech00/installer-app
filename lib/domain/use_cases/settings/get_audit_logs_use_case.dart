import '../../entities/audit_log_entity.dart';
import '../../repositories/audit_log_repository.dart';

class GetAuditLogsUseCase {
  final IAuditLogRepository repository;

  GetAuditLogsUseCase(this.repository);

  Future<List<AuditLogEntity>> execute() async {
    return await repository.getAllLogs();
  }

  Future<int> addLog(AuditLogEntity log) async {
    return await repository.insertLog(log);
  }

  Future<void> clearAll() async {
    await repository.clearLogs();
  }
}
