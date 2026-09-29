import '../../entities/panel_user_entity.dart';
import '../../repositories/panel_user_repository.dart';

class SavePanelUserUseCase {
  final IPanelUserRepository repository;

  SavePanelUserUseCase(this.repository);

  Future<int> call(PanelUserEntity panelUser) async {
    if (panelUser.id != null && panelUser.id! > 0) {
      return await repository.updatePanelUser(panelUser);
    } else {
      return await repository.insertPanelUser(panelUser);
    }
  }
}
