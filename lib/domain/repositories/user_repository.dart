import '../entities/user_entity.dart';

abstract class IUserRepository {
  Future<List<UserEntity>> getAllUsers();
  Future<UserEntity?> getUserById(int id);
  Future<UserEntity?> getFirstUser();
  Future<int> insertUser(UserEntity user);
  Future<int> updateUser(UserEntity user);
  Future<int> deleteUser(int id);
  Future<bool> verifyPasscode(String enteredPin);
  Future<void> savePasscode(String pin);
}
