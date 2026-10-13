import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';

class WatchCommandUseCase {
  final ICommandRepository _repository;

  WatchCommandUseCase(this._repository);

  Stream<PendingCommand?> call(int commandId) {
    return _repository.watchCommand(commandId);
  }

  Stream<List<PendingCommand>> watchPanel(int panelId) {
    return _repository.watchPanelCommands(panelId);
  }
}
