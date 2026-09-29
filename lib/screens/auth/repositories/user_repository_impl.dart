import 'package:di_cqur/domain/entities/user_entity.dart';
import 'package:di_cqur/domain/repositories/user_repository.dart';
import 'package:di_cqur/data/data_sources/local/user_local_datasource.dart';
import 'package:di_cqur/data/models/user_model.dart';

class UserRepositoryImpl implements IUserRepository {
  final UserLocalDataSource localDataSource;

  UserRepositoryImpl(this.localDataSource);

  UserEntity _toEntity(UserModel model) {
    return UserEntity(
      id: model.id,
      name: model.name,
      email: model.email,
      userId: model.userId,
      phoneNo: model.phoneNo,
      company: model.company,
      address: model.address,
      password: model.password,
    );
  }

  UserModel _toModel(UserEntity entity) {
    return UserModel(
      id: entity.id,
      name: entity.name,
      email: entity.email,
      userId: entity.userId,
      phoneNo: entity.phoneNo,
      company: entity.company,
      address: entity.address,
      password: entity.password,
    );
  }

  @override
  Future<List<UserEntity>> getAllUsers() async {
    final models = await localDataSource.getAllUsers();
    return models.map(_toEntity).toList();
  }

  @override
  Future<UserEntity?> getUserById(int id) async {
    final model = await localDataSource.getUserById(id);
    return model != null ? _toEntity(model) : null;
  }

  @override
  Future<UserEntity?> getFirstUser() async {
    final model = await localDataSource.getFirstUser();
    return model != null ? _toEntity(model) : null;
  }

  @override
  Future<int> insertUser(UserEntity user) async {
    return await localDataSource.insertUser(_toModel(user));
  }

  @override
  Future<int> updateUser(UserEntity user) async {
    return await localDataSource.updateUser(_toModel(user));
  }

  @override
  Future<int> deleteUser(int id) async {
    return await localDataSource.deleteUser(id);
  }

  @override
  Future<bool> verifyPasscode(String enteredPin) async {
    return await localDataSource.verifyPasscode(enteredPin);
  }

  @override
  Future<void> savePasscode(String pin) async {
    await localDataSource.savePasscode(pin);
  }
}
