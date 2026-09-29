import 'package:di_cqur/core/errors/exceptions.dart';
import 'package:di_cqur/screens/auth/repositories/auth_db_service.dart';
import 'db/db_helper/helper.dart';
import 'package:di_cqur/data/models/user_model.dart';

abstract class UserLocalDataSource {
  Future<List<UserModel>> getAllUsers();
  Future<UserModel?> getUserById(int id);
  Future<UserModel?> getFirstUser();
  Future<int> insertUser(UserModel user);
  Future<int> updateUser(UserModel user);
  Future<int> deleteUser(int id);
  Future<bool> verifyPasscode(String enteredPin);
  Future<void> savePasscode(String pin);
}

class UserLocalDataSourceImpl implements UserLocalDataSource {
  static const String tableName = 'users';

  @override
  Future<List<UserModel>> getAllUsers() async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(tableName);
      return result.map((e) => UserModel.fromMap(e)).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to fetch users: $e');
    }
  }

  @override
  Future<UserModel?> getUserById(int id) async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (result.isNotEmpty) {
        return UserModel.fromMap(result.first);
      }
      return null;
    } catch (e) {
      throw AppDatabaseException('Failed to fetch user by id: $e');
    }
  }

  @override
  Future<UserModel?> getFirstUser() async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(tableName, limit: 1);
      if (result.isNotEmpty) {
        return UserModel.fromMap(result.first);
      }
      return null;
    } catch (e) {
      throw AppDatabaseException('Failed to fetch first user: $e');
    }
  }

  @override
  Future<int> insertUser(UserModel user) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.insert(tableName, user.toMap());
    } catch (e) {
      throw AppDatabaseException('Failed to insert user: $e');
    }
  }

  @override
  Future<int> updateUser(UserModel user) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.update(
        tableName,
        user.toMap(),
        where: 'id = ?',
        whereArgs: [user.id],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to update user: $e');
    }
  }

  @override
  Future<int> deleteUser(int id) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.delete(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      throw AppDatabaseException('Failed to delete user: $e');
    }
  }

  @override
  Future<bool> verifyPasscode(String enteredPin) async {
    try {
      final storedPasscode = await AuthDbService.getStoredPasscode();
      return storedPasscode == enteredPin;
    } catch (e) {
      throw AppDatabaseException('Failed to verify passcode: $e');
    }
  }

  @override
  Future<void> savePasscode(String pin) async {
    try {
      await AuthDbService.savePasscodeAndEnableBiometric(pin);
    } catch (e) {
      throw AppDatabaseException('Failed to save passcode: $e');
    }
  }
}
