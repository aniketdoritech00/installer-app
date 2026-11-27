import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';
import 'package:di_cqur/screens/panel_users/services/panel_user_update_service.dart';

class PanelUserRepository {
  PanelUserRepository();

  Future<int> insertUser(PanelUserModel user) async {
    final db = await AppDatabase.instance.database;
    final existing = await db.query(
      'panel_users',
      where: 'panel_sim_number = ? AND code_id = ?',
      whereArgs: [user.panelSimNumber, user.panelCode],
      limit: 1,
    );
    if (existing.isEmpty && user.panelCode != null) {
      final fallbackExisting = await db.query(
        'panel_users',
        where: 'code_id = ?',
        whereArgs: [user.panelCode],
        limit: 1,
      );
      if (fallbackExisting.isNotEmpty) {
        final existingId = fallbackExisting.first['id'] as int;
        await db.update(
          'panel_users',
          user.toMap()..remove('id'),
          where: 'id = ?',
          whereArgs: [existingId],
        );
        return existingId;
      }
    }
    if (existing.isNotEmpty) {
      final existingId = existing.first['id'] as int;
      await db.update(
        'panel_users',
        user.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [existingId],
      );
      return existingId;
    }
    return await db.insert('panel_users', user.toMap()..remove('id'));
  }

  Future<List<PanelUserModel>> getAllUsersBySimNumber(String simNumber) async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'panel_users',
      where: 'panel_sim_number = ?',
      whereArgs: [simNumber],
      orderBy: 'created_at DESC',
    );
    return maps.map(PanelUserModel.fromMap).toList();
  }

  Stream<List<PanelUserModel>> watchUsersBySimNumber(String simNumber) async* {
    yield await getAllUsersBySimNumber(simNumber);

    yield* PanelUserUpdateService().onUserUpdated.asyncMap((event) async {
      return await getAllUsersBySimNumber(simNumber);
    });
  }

  Future<List<PanelUserModel>> getUsersByGroup(String group) async {
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'panel_users',
      where: 'receiver_group = ?',
      whereArgs: [group],
    );
    return maps.map(PanelUserModel.fromMap).toList();
  }

  Future<int> deleteUser(int id) async {
    final db = await AppDatabase.instance.database;
    return db.delete('panel_users', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAll() async {
    final db = await AppDatabase.instance.database;
    await db.delete('panel_users');
  }
}
