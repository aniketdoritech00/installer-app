import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';

class EnqueueCommandUseCase {
  final ICommandRepository _repository;

  EnqueueCommandUseCase(this._repository);

  Future<PendingCommand> call({
    required int panelId,
    required String command,
    required CommandKey commandKey,
    int? maxAttempts,
    int priority = 0,
  }) async {
    return await _repository.enqueue(
      panelId: panelId,
      command: command,
      commandKey: commandKey,
      maxAttempts: maxAttempts,
      priority: priority,
    );
  }
}
