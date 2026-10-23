import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/settings_model/sync_log_model.dart';

class SyncLogRepository {
  static const table = 'user_activity_log';

  Future<void> insert(SyncLogModel model) async {
    final db = await AppDatabase.instance.database;
    await db.insert(table, model.toMap());
  }

  Future<List<SyncLogModel>> getByUser(String userId) async {
    final db = await AppDatabase.instance.database;
    final res = await db.query(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'activity_ts DESC',
    );

    return res.map(SyncLogModel.fromMap).toList();
  }

  Future<void> clearUser(String userId) async {
    final db = await AppDatabase.instance.database;
    await db.delete(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}
