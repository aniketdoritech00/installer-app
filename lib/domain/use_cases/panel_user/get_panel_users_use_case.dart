import '../../entities/panel_user_entity.dart';
import '../../repositories/panel_user_repository.dart';

class GetPanelUsersUseCase {
  final IPanelUserRepository repository;

  GetPanelUsersUseCase(this.repository);

  Future<List<PanelUserEntity>> call(String simNumber) async {
    return await repository.getPanelUsers(simNumber);
  }
}
