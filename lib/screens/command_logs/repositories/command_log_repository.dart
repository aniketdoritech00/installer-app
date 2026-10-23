import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/domain/entities/command_log_entity.dart';
import 'package:di_cqur/domain/repositories/command_log_repository.dart';

class LocalCommandLogRepository {
  static const String actionTable = 'action_logs';
  static const String commandTable = 'command_logs';

  Future<int> insert(CommandLog log, {String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;
    return await db.insert(tableName, log.toMap());
  }

  Future<List<CommandLog>> getAll({String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableName,
      orderBy: 'sent_at DESC',
    );
    return List.generate(maps.length, (i) => CommandLog.fromMap(maps[i]));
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

  Future<int> clear({String tableName = commandTable}) async {
    final db = await AppDatabase.instance.database;
    return await db.delete(tableName);
  }
}

typedef CommandLogRepository = LocalCommandLogRepository;

class CommandLogRepositoryImpl implements ICommandLogRepository {
  final CommandLogRepository localRepo;

  CommandLogRepositoryImpl(this.localRepo);

  CommandLogEntity _toEntity(CommandLog model) {
    return CommandLogEntity(
      id: model.id,
      userId: model.userId,
      phoneNo: model.phoneNo,
      command: model.command,
      sentAt: model.sentAt,
      status: model.status,
    );
  }

  CommandLog _toModel(CommandLogEntity entity) {
    return CommandLog(
      id: entity.id,
      userId: entity.userId,
      phoneNo: entity.phoneNo,
      command: entity.command,
      sentAt: entity.sentAt,
      status: entity.status,
    );
  }

  @override
  Future<List<CommandLogEntity>> getAllLogs() async {
    final models = await localRepo.getAll();
    return models.map(_toEntity).toList();
  }

  @override
  Future<int> insertLog(CommandLogEntity log) async {
    await localRepo.insert(_toModel(log));
    return 1;
  }

  @override
  Future<void> clearLogs() async {
    await localRepo.clear();
  }
}

