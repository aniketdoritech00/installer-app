import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/user_model.dart';

class UserRepository {
  Future<UserModel?> getById(int id) async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return UserModel.fromMap(maps.first);
    }
    return null;
  }

  Future<List<UserModel>> getAll() async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query('users');
    return maps.map((e) => UserModel.fromMap(e)).toList();
  }

  Future<UserModel?> getByPhone(String phone) async {
    final db = await AppDatabase.instance.database;
    final normalized = AppUtils.cleanPhoneNumber(phone);
    final maps = await db.query('users');
    for (final map in maps) {
      if (AppUtils.cleanPhoneNumber(map['phoneNo']?.toString()) == normalized) {
        return UserModel.fromMap(map);
      }
    }
    return null;
  }

  Future<UserModel?> getFirstUser() async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      'users',
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return UserModel.fromMap(maps.first);
    }
    return null;
  }

  Future<int> insertUser(UserModel user) async {
    final db = await AppDatabase.instance.database;
    return await db.insert('users', user.toMap());
  }

  Future<int> updateUser(UserModel user) async {
    final db = await AppDatabase.instance.database;
    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  Future<int> insert(UserModel user) => insertUser(user);

  Future<int> update(UserModel user) => updateUser(user);

  Future<int> delete(int id) async {
    final db = await AppDatabase.instance.database;
    return await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }
}
