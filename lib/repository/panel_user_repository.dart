import 'package:sqflite/sqflite.dart';
import '../db/db_helper/helper.dart';
import '../db/db_model/settings_model/panel_user_model.dart';

class PanelUserRepository {
  PanelUserRepository();

  /// Insert user
  Future<int> insertUser(PanelUserModel user) async {
    final db = await AppDatabase.instance.database;

    final existing = await db.query(
      'panel_users',
      where: 'panel_sim_number = ? AND code_id = ?',
      whereArgs: [user.panelSimNumber, user.panelCode],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final existingId = existing.first['id'] as int;
      await db.update(
        'panel_users',
        user.toMap()..remove('id'), // never overwrite the primary key
        where: 'id = ?',
        whereArgs: [existingId],
      );
      print('userdata ${user.toJson()}');
      return existingId; // same id preserved — FK-safe
    }

    return await db.insert('panel_users', user.toMap()..remove('id'));
  }
  // Future<int> insertUser(PanelUserModel user) async {
  //   final db = await AppDatabase.instance.database;
  //   return await db.insert(
  //     'panel_users',
  //     user.toMap(),
  //     conflictAlgorithm: ConflictAlgorithm.replace,
  //   );
  // }

  /// Get all users
  Future<List<PanelUserModel>> getAllUsersBySimNumber(String simNumber) async {
    final db = await AppDatabase.instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'panel_users',
      where: 'panel_sim_number = ?',
      whereArgs: [simNumber],
      orderBy: 'created_at DESC',
    );

    return maps.map((e) => PanelUserModel.fromMap(e)).toList();
  }

  /// Get users by group
  Future<List<PanelUserModel>> getUsersByGroup(String group) async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'panel_users',
      where: 'receiver_group = ?',
      whereArgs: [group],
    );

    return maps.map((e) => PanelUserModel.fromMap(e)).toList();
  }

  /// Delete user
  Future<int> deleteUser(int id) async {
    final db = await AppDatabase.instance.database;
    return await db.delete('panel_users', where: 'id = ?', whereArgs: [id]);
  }

  /// Clear table
  Future<void> clearAll() async {
    final db = await AppDatabase.instance.database;
    await db.delete('panel_users');
  }
}
