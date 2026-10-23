import '../entities/command_log_entity.dart';

abstract class ICommandLogRepository {
  Future<List<CommandLogEntity>> getAllLogs();
  Future<int> insertLog(CommandLogEntity log);
  Future<void> clearLogs();
}
