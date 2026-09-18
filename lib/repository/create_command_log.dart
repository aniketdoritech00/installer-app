

import '../db/db_helper/helper.dart';
import '../db/db_model/command_log_model.dart';

class CommandLogRepository {
  static const String commandTable = 'command_logs';
  static const String actionTable = 'action_logs';

  /// Insert command log
  Future<void> insert(CommandLog log, {String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;
    await db.insert(tableName, log.toMap());
  }

  /// Fetch all logs (latest first)
  Future<List<CommandLog>> getAll({String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;

    final result = await db.query(
      tableName,
      orderBy: 'sent_at DESC',
    );

    return result.map((e) => CommandLog.fromMap(e)).toList();
  }

  /// Fetch logs by user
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

  /// Clear all logs
  Future<void> clear({String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;
    await db.delete(tableName);
  }
}
