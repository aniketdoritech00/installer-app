import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';

class LocalCommandLogRepository {
  static const String actionTable = 'action_logs';
  static const String commandTable = 'command_logs';

  Future<int> insert(CommandLog log, {required String tableName}) async {
    final db = await AppDatabase.instance.database;
    return await db.insert(tableName, log.toMap());
  }

  Future<List<CommandLog>> getAll({required String tableName}) async {
    final db = await AppDatabase.instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      orderBy: 'sent_at DESC',
    );
    return List.generate(maps.length, (i) => CommandLog.fromMap(maps[i]));
  }

  Future<int> clear({required String tableName}) async {
    final db = await AppDatabase.instance.database;
    return await db.delete(tableName);
  }
}
