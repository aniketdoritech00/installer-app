import 'package:di_cqur/domain/repositories/command_repository.dart';

class CancelPanelCommandsUseCase {
  final ICommandRepository _repository;

  CancelPanelCommandsUseCase(this._repository);

  Future<int> call(int panelId) async {
    return await _repository.cancelPanelCommands(panelId);
  }
}
