

import '../db/db_helper/helper.dart';
import '../db/db_model/user_model.dart';

class UserRepository {
  static const String tableName = 'users';

  /// Insert user
  Future<int> insert(UserModel user) async {
    final db = await AppDatabase.instance.database;
    return await db.insert(tableName, user.toMap());
  }

  /// Fetch all users
  Future<List<UserModel>> getAll() async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      orderBy: 'name ASC',
    );

    return result.map((e) => UserModel.fromMap(e)).toList();
  }

  /// Get user by id
  Future<UserModel?> getById(int id) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return UserModel.fromMap(result.first);
  }
  Future<UserModel?> getFirstUser() async {
    final db = await AppDatabase.instance.database;
    final result = await db.query(
      tableName,
      limit: 1,
    );

    if (result.isNotEmpty) {
      return UserModel.fromMap(result.first);
    }

    return null;
  }
  /// Get user by phone number
  Future<UserModel?> getByPhone(String phoneNo) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      where: 'phone_no = ?',
      whereArgs: [phoneNo],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return UserModel.fromMap(result.first);
  }

  /// Update user
  Future<void> update(UserModel user) async {
    final db = await AppDatabase.instance.database;

    await db.update(
      tableName,
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  /// Delete user
  Future<void> delete(int id) async {
    final db = await AppDatabase.instance.database;

    await db.delete(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
