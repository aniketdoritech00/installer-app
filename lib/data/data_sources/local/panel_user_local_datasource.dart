import 'package:di_cqur/core/errors/exceptions.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/panel_user_model.dart';

abstract class PanelUserLocalDataSource {
  Future<List<PanelUserModel>> getAllUsersBySimNumber(String simNumber);
  Future<int> insertUser(PanelUserModel user);
  Future<int> deleteUser(int id);
}

class PanelUserLocalDataSourceImpl implements PanelUserLocalDataSource {
  static const String tableName = 'pannel_users';

  @override
  Future<List<PanelUserModel>> getAllUsersBySimNumber(String simNumber) async {
    try {
      final db = await AppDatabase.instance.database;
      final result = await db.query(
        tableName,
        where: 'panel_code = ?',
        whereArgs: [simNumber],
      );
      return result.map((e) => PanelUserModel.fromMap(e)).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to fetch panel users: $e');
    }
  }

  @override
  Future<int> insertUser(PanelUserModel user) async {
    try {
      final db = await AppDatabase.instance.database;
      return await db.insert(tableName, user.toMap());
    } catch (e) {
      throw AppDatabaseException('Failed to insert panel user: $e');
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
      throw AppDatabaseException('Failed to delete panel user: $e');
    }
  }
}
