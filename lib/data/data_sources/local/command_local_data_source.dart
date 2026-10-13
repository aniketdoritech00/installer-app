import 'dart:async';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/models/pending_command_model.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:sqflite/sqflite.dart';

class CommandLocalDataSource {
  final _changeStreamController = StreamController<void>.broadcast();

  Stream<void> get changeStream => _changeStreamController.stream;

  void notifyChange() {
    _changeStreamController.add(null);
  }

  Future<Database> get _db async => await AppDatabase.instance.database;

  /// Enqueues a command. If an active command with same (panel_id, command_key) exists, returns it.
  Future<PendingCommandModel> enqueue(PendingCommandModel command) async {
    final db = await _db;

    // Check for existing active command
    final existing = await db.query(
      'pending_commands',
      where: 'panel_id = ? AND command_key = ? AND status IN (?, ?)',
      whereArgs: [
        command.panelId,
        command.commandKey.toDbString(),
        CommandStatus.queued.toDbString(),
        CommandStatus.waiting.toDbString(),
      ],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return PendingCommandModel.fromMap(existing.first);
    }

    final map = command.toMap();
    final id = await db.insert(
      'pending_commands',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    notifyChange();
    return PendingCommandModel.fromEntity(command.copyWith(id: id));
  }

  Future<PendingCommandModel?> getCommandById(int id) async {
    final db = await _db;
    final res = await db.query(
      'pending_commands',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return PendingCommandModel.fromMap(res.first);
  }

  Future<PendingCommandModel?> getActiveCommandForPanel(int panelId) async {
    final db = await _db;
    final res = await db.query(
      'pending_commands',
      where: 'panel_id = ? AND status = ?',
      whereArgs: [panelId, CommandStatus.waiting.toDbString()],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return PendingCommandModel.fromMap(res.first);
  }

  Future<PendingCommandModel?> getNextQueuedCommandForPanel(int panelId) async {
    final db = await _db;
    final res = await db.query(
      'pending_commands',
      where: 'panel_id = ? AND status = ?',
      whereArgs: [panelId, CommandStatus.queued.toDbString()],
      orderBy: 'priority DESC, created_at ASC',
      limit: 1,
    );
    if (res.isEmpty) return null;
    return PendingCommandModel.fromMap(res.first);
  }

  Future<PendingCommandModel?> getGlobalActiveCommand() async {
    final db = await _db;
    final res = await db.query(
      'pending_commands',
      where: 'status IN (?, ?)',
      whereArgs: [
        CommandStatus.queued.toDbString(),
        CommandStatus.waiting.toDbString(),
      ],
      orderBy: 'priority DESC, created_at ASC',
      limit: 1,
    );
    if (res.isEmpty) return null;
    return PendingCommandModel.fromMap(res.first);
  }

  Future<List<PendingCommandModel>> getPendingCommandsForPanel(int panelId) async {
    final db = await _db;
    final res = await db.query(
      'pending_commands',
      where: 'panel_id = ?',
      whereArgs: [panelId],
      orderBy: 'created_at DESC',
      limit: 50,
    );
    return res.map((m) => PendingCommandModel.fromMap(m)).toList();
  }

  Future<List<PendingCommandModel>> getAllActiveCommands() async {
    final db = await _db;
    final res = await db.query(
      'pending_commands',
      where: 'status IN (?, ?)',
      whereArgs: [
        CommandStatus.queued.toDbString(),
        CommandStatus.waiting.toDbString(),
      ],
      orderBy: 'priority DESC, created_at ASC',
    );
    return res.map((m) => PendingCommandModel.fromMap(m)).toList();
  }

  Future<bool> updateCommandStatus({
    required int id,
    required CommandStatus status,
    int? attempt,
    int? lastSentAt,
    int? deadlineAt,
    int? resolvedAt,
    CommandStatus? expectedCurrentStatus,
  }) async {
    final db = await _db;
    final Map<String, dynamic> values = {
      'status': status.toDbString(),
    };

    if (attempt != null) values['attempt'] = attempt;
    if (lastSentAt != null) values['last_sent_at'] = lastSentAt;
    if (deadlineAt != null) values['deadline_at'] = deadlineAt;
    if (resolvedAt != null) values['resolved_at'] = resolvedAt;

    String where = 'id = ?';
    List<dynamic> whereArgs = [id];

    if (expectedCurrentStatus != null) {
      where += ' AND status = ?';
      whereArgs.add(expectedCurrentStatus.toDbString());
    }

    final count = await db.update(
      'pending_commands',
      values,
      where: where,
      whereArgs: whereArgs,
    );

    if (count > 0) {
      notifyChange();
      return true;
    }
    return false;
  }

  Future<int> cancelPanelCommands(int panelId) async {
    final db = await _db;
    final count = await db.update(
      'pending_commands',
      {
        'status': CommandStatus.cancelled.toDbString(),
        'resolved_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'panel_id = ? AND status IN (?, ?)',
      whereArgs: [
        panelId,
        CommandStatus.queued.toDbString(),
        CommandStatus.waiting.toDbString(),
      ],
    );
    if (count > 0) {
      notifyChange();
    }
    return count;
  }
}
