import 'package:di_cqur/domain/entities/command_log_entity.dart';
import 'package:di_cqur/domain/repositories/command_log_repository.dart';
import 'package:di_cqur/screens/logs/repositories/create_command_log.dart';
import 'package:di_cqur/data/models/command_log_model.dart';

class CommandLogRepositoryImpl implements ICommandLogRepository {
  final CommandLogRepository localRepo;

  CommandLogRepositoryImpl(this.localRepo);

  CommandLogEntity _toEntity(CommandLog model) {
    return CommandLogEntity(
      id: model.id,
      userId: model.userId,
      phoneNo: model.phoneNo,
      command: model.command,
      sentAt: model.sentAt,
      status: model.status,
    );
  }

  CommandLog _toModel(CommandLogEntity entity) {
    return CommandLog(
      id: entity.id,
      userId: entity.userId,
      phoneNo: entity.phoneNo,
      command: entity.command,
      sentAt: entity.sentAt,
      status: entity.status,
    );
  }

  @override
  Future<List<CommandLogEntity>> getAllLogs() async {
    final models = await localRepo.getAll();
    return models.map(_toEntity).toList();
  }

  @override
  Future<int> insertLog(CommandLogEntity log) async {
    await localRepo.insert(_toModel(log));
    return 1;
  }

  @override
  Future<void> clearLogs() async {
    await localRepo.clear();
  }
}
