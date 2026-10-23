import '../entities/panel_user_entity.dart';

abstract class IPanelUserRepository {
  Future<List<PanelUserEntity>> getPanelUsers(String simNumber);
  Future<int> insertPanelUser(PanelUserEntity panelUser);
  Future<int> updatePanelUser(PanelUserEntity panelUser);
  Future<int> deletePanelUser(int id);
}
