import 'package:di_cqur/domain/entities/panel_user_entity.dart';
import 'package:di_cqur/domain/repositories/panel_user_repository.dart';
import 'package:di_cqur/data/data_sources/local/panel_user_local_datasource.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';

class PanelUserRepositoryImpl implements IPanelUserRepository {
  final PanelUserLocalDataSource localDataSource;

  PanelUserRepositoryImpl(this.localDataSource);

  PanelUserEntity _toEntity(PanelUserModel model) {
    return PanelUserEntity(
      id: model.id,
      userId: model.userId,
      panelSimNumber: model.panelSimNumber,
      name: model.name ?? '',
      phoneNo: model.phoneNo,
      userType: model.userType ?? 'Master',
      userTypeIndex: model.userTypeIndex ?? 0,
      receiverGroup: model.receiverGroup ?? 'Group 1',
      createdAt: model.createdAt,
      panelCode: model.panelCode,
    );
  }

  PanelUserModel _toModel(PanelUserEntity entity) {
    return PanelUserModel(
      id: entity.id,
      userId: entity.userId,
      panelSimNumber: entity.panelSimNumber,
      name: entity.name,
      phoneNo: entity.phoneNo,
      userType: entity.userType,
      userTypeIndex: entity.userTypeIndex,
      receiverGroup: entity.receiverGroup,
      createdAt: entity.createdAt,
      panelCode: entity.panelCode,
    );
  }

  @override
  Future<List<PanelUserEntity>> getPanelUsers(String simNumber) async {
    final models = await localDataSource.getAllUsersBySimNumber(simNumber);
    return models.map(_toEntity).toList();
  }

  @override
  Future<int> insertPanelUser(PanelUserEntity panelUser) async {
    return await localDataSource.insertUser(_toModel(panelUser));
  }

  @override
  Future<int> updatePanelUser(PanelUserEntity panelUser) async {
    return await localDataSource.insertUser(_toModel(panelUser));
  }

  @override
  Future<int> deletePanelUser(int id) async {
    return await localDataSource.deleteUser(id);
  }
}
