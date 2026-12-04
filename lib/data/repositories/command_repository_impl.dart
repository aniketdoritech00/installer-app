import 'dart:async';
import 'package:di_cqur/data/data_sources/local/command_local_data_source.dart';
import 'package:di_cqur/data/models/pending_command_model.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';

class CommandRepositoryImpl implements ICommandRepository {
  final CommandLocalDataSource _dataSource;

  CommandRepositoryImpl(this._dataSource);

  @override
  Future<PendingCommand> enqueue({
    required int panelId,
    required String command,
    required CommandKey commandKey,
    int? maxAttempts,
    int priority = 0,
  }) async {
    final model = PendingCommandModel(
      panelId: panelId,
      command: command,
      commandKey: commandKey,
      status: CommandStatus.queued,
      attempt: 0,
      maxAttempts: maxAttempts ?? commandKey.defaultMaxAttempts,
      priority: priority != 0 ? priority : (commandKey.isHighPriority ? 1 : 0),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );

    return await _dataSource.enqueue(model);
  }

  @override
  Stream<PendingCommand?> watchCommand(int commandId) {
    late final StreamController<PendingCommand?> controller;
    StreamSubscription<void>? sub;
    controller = StreamController<PendingCommand?>(
      onListen: () async {
        sub = _dataSource.changeStream.listen((_) async {
          final latest = await _dataSource.getCommandById(commandId);
          if (!controller.isClosed) {
            controller.add(latest);
          }
        });
        final initial = await _dataSource.getCommandById(commandId);
        if (!controller.isClosed) {
          controller.add(initial);
        }
      },
      onCancel: () async {
        await sub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Stream<List<PendingCommand>> watchPanelCommands(int panelId) async* {
    yield await _dataSource.getPendingCommandsForPanel(panelId);
    yield* _dataSource.changeStream.asyncMap((_) async {
      return await _dataSource.getPendingCommandsForPanel(panelId);
    });
  }

  @override
  Future<PendingCommand?> getActiveCommandForPanel(int panelId) async {
    return await _dataSource.getActiveCommandForPanel(panelId);
  }

  @override
  Future<PendingCommand?> getNextQueuedCommandForPanel(int panelId) async {
    return await _dataSource.getNextQueuedCommandForPanel(panelId);
  }

  @override
  Future<PendingCommand?> getCommandById(int id) async {
    return await _dataSource.getCommandById(id);
  }

  @override
  Future<PendingCommand?> getGlobalActiveCommand() async {
    return await _dataSource.getGlobalActiveCommand();
  }

  @override
  Stream<PendingCommand?> watchGlobalActiveCommand() async* {
    yield await _dataSource.getGlobalActiveCommand();
    yield* _dataSource.changeStream.asyncMap((_) async {
      return await _dataSource.getGlobalActiveCommand();
    });
  }

  @override
  Future<List<PendingCommand>> getAllActiveCommands() async {
    return await _dataSource.getAllActiveCommands();
  }

  @override
  Future<bool> updateCommandStatus({
    required int id,
    required CommandStatus status,
    int? attempt,
    int? lastSentAt,
    int? deadlineAt,
    int? resolvedAt,
    CommandStatus? expectedCurrentStatus,
  }) async {
    return await _dataSource.updateCommandStatus(
      id: id,
      status: status,
      attempt: attempt,
      lastSentAt: lastSentAt,
      deadlineAt: deadlineAt,
      resolvedAt: resolvedAt,
      expectedCurrentStatus: expectedCurrentStatus,
    );
  }

  @override
  Future<int> cancelPanelCommands(int panelId) async {
    return await _dataSource.cancelPanelCommands(panelId);
  }

  @override
  void notifyListeners() {
    _dataSource.notifyChange();
  }
}
