import '../../entities/command_log_entity.dart';
import '../../repositories/command_log_repository.dart';

class GetCommandLogsUseCase {
  final ICommandLogRepository repository;

  GetCommandLogsUseCase(this.repository);

  Future<List<CommandLogEntity>> execute() async {
    return await repository.getAllLogs();
  }

  Future<int> addLog(CommandLogEntity log) async {
    return await repository.insertLog(log);
  }

  Future<void> clearAll() async {
    await repository.clearLogs();
  }
}
