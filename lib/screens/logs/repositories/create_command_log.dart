import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/command_log_model.dart';

class CommandLogRepository {
  static const String commandTable = 'command_logs';
  static const String actionTable = 'action_logs';

  Future<void> insert(CommandLog log, {String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;
    await db.insert(tableName, log.toMap());
  }

  Future<List<CommandLog>> getAll({String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      orderBy: 'sent_at DESC',
    );

    return result.map((e) => CommandLog.fromMap(e)).toList();
  }

  Future<List<CommandLog>> getByUser(int userId,
      {String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'sent_at DESC',
    );

    return result.map((e) => CommandLog.fromMap(e)).toList();
  }

  Future<void> clear({String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
