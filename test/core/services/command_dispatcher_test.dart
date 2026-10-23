import 'package:di_cqur/core/services/command_dispatcher.dart';
import 'package:di_cqur/core/services/send_command_service.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';
import 'package:di_cqur/domain/use_cases/command/enqueue_command_use_case.dart';
import 'package:di_cqur/domain/use_cases/command/watch_command_use_case.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCommandRepository implements ICommandRepository {
  final List<PendingCommand> db = [];
  int _idCounter = 1;

  @override
  Future<PendingCommand> enqueue({
    required int panelId,
    required String command,
    required CommandKey commandKey,
    int? maxAttempts,
    int priority = 0,
  }) async {
    final existing = db.where(
      (c) =>
          c.panelId == panelId &&
          c.commandKey == commandKey &&
          c.status.isActive,
    );
    if (existing.isNotEmpty) return existing.first;

    final pending = PendingCommand(
      id: _idCounter++,
      panelId: panelId,
      command: command,
      commandKey: commandKey,
      status: CommandStatus.queued,
      attempt: 0,
      maxAttempts: maxAttempts ?? commandKey.defaultMaxAttempts,
      priority: priority,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    db.add(pending);
    return pending;
  }

  @override
  Future<PendingCommand?> getGlobalActiveCommand() async {
    final res = db.where((c) => c.status.isActive).toList();
    if (res.isEmpty) return null;
    res.sort((a, b) {
      final p = b.priority.compareTo(a.priority);
      if (p != 0) return p;
      return a.createdAt.compareTo(b.createdAt);
    });
    return res.first;
  }

  @override
  Future<PendingCommand?> getCommandById(int id) async {
    final matches = db.where((c) => c.id == id);
    return matches.isNotEmpty ? matches.first : null;
  }

  @override
  Stream<PendingCommand?> watchGlobalActiveCommand() async* {
    yield await getGlobalActiveCommand();
  }

  @override
  Future<PendingCommand?> getActiveCommandForPanel(int panelId) async {
    final res = db.where(
      (c) => c.panelId == panelId && c.status == CommandStatus.waiting,
    );
    return res.isNotEmpty ? res.first : null;
  }

  @override
  Future<PendingCommand?> getNextQueuedCommandForPanel(int panelId) async {
    final res = db
        .where((c) => c.panelId == panelId && c.status == CommandStatus.queued)
        .toList();
    if (res.isEmpty) return null;
    res.sort((a, b) {
      final p = b.priority.compareTo(a.priority);
      if (p != 0) return p;
      return a.createdAt.compareTo(b.createdAt);
    });
    return res.first;
  }

  @override
  Future<List<PendingCommand>> getAllActiveCommands() async {
    return db.where((c) => c.status.isActive).toList();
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
    final idx = db.indexWhere((c) => c.id == id);
    if (idx == -1) return false;

    if (expectedCurrentStatus != null &&
        db[idx].status != expectedCurrentStatus) {
      return false;
    }

    db[idx] = db[idx].copyWith(
      status: status,
      attempt: attempt ?? db[idx].attempt,
      lastSentAt: lastSentAt ?? db[idx].lastSentAt,
      deadlineAt: deadlineAt ?? db[idx].deadlineAt,
      resolvedAt: resolvedAt ?? db[idx].resolvedAt,
    );
    return true;
  }

  @override
  Future<int> cancelPanelCommands(int panelId) async {
    int count = 0;
    for (int i = 0; i < db.length; i++) {
      if (db[i].panelId == panelId && db[i].status.isActive) {
        db[i] = db[i].copyWith(status: CommandStatus.cancelled);
        count++;
      }
    }
    return count;
  }

  @override
  Stream<PendingCommand?> watchCommand(int commandId) async* {
    final idx = db.indexWhere((c) => c.id == commandId);
    yield idx != -1 ? db[idx] : null;
  }

  @override
  Stream<List<PendingCommand>> watchPanelCommands(int panelId) async* {
    yield db.where((c) => c.panelId == panelId).toList();
  }

  @override
  void notifyListeners() {}
}

class FakeSendCommandService implements SendCommandService {
  bool sendSuccess = true;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #send) {
      return Future.value(
        sendSuccess
            ? CommandResult.ok('MODE 1')
            : CommandResult.fail('Send error'),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  late FakeCommandRepository repository;
  late EnqueueCommandUseCase enqueueCommandUseCase;
  late WatchCommandUseCase watchCommandUseCase;
  late FakeSendCommandService sendCommandService;
  late CommandDispatcher dispatcher;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    repository = FakeCommandRepository();
    enqueueCommandUseCase = EnqueueCommandUseCase(repository);
    watchCommandUseCase = WatchCommandUseCase(repository);
    sendCommandService = FakeSendCommandService();

    dispatcher = CommandDispatcher(
      repository: repository,
      enqueueCommandUseCase: enqueueCommandUseCase,
      watchCommandUseCase: watchCommandUseCase,
      sendCommandService: sendCommandService,
    );
  });

  tearDown(() {
    dispatcher.dispose();
  });

  test('Enqueue command adds to queue', () async {
    final cmd = await dispatcher.enqueueAndPump(
      panelId: 1,
      command: 'MODE 1',
      commandKey: CommandKey.arm,
    );

    expect(cmd.id, equals(1));
    expect(cmd.status, equals(CommandStatus.queued));
    expect(repository.db.length, equals(1));
  });

  test('Deduplication returns active command without duplicate', () async {
    final first = await dispatcher.enqueueAndPump(
      panelId: 1,
      command: 'MODE 1',
      commandKey: CommandKey.arm,
    );

    // Override the wait timer from first call to allow us to make another global call,
    // although wait we added `getGlobalActiveCommand()` check that prevents two commands being enqueued globally
    expect(first.id, equals(1));
    expect(repository.db.length, equals(1));

    // When enqueueing with cancelExisting: false, it returns the already active command
    final second = await dispatcher.enqueueAndPump(
      panelId: 1,
      command: 'MODE 1',
      commandKey: CommandKey.arm,
      cancelExisting: false,
    );
    expect(second.id, equals(first.id));
    expect(repository.db.length, equals(1));
  });

  test('High priority panic command orders first in queue', () async {
    // manually add to db to skip the enqueue global check
    repository.db.add(
      PendingCommand(
        id: 1,
        panelId: 1,
        command: 'TIME 123',
        commandKey: CommandKey.syncTime,
        status: CommandStatus.queued,
        createdAt: 1,
        priority: 0,
      ),
    );

    repository.db.add(
      PendingCommand(
        id: 2,
        panelId: 1,
        command: 'PANIC',
        commandKey: CommandKey.panic,
        status: CommandStatus.queued,
        createdAt: 2,
        priority: 1,
      ),
    );

    final next = await repository.getNextQueuedCommandForPanel(1);
    expect(next?.commandKey, equals(CommandKey.panic));
  });
}
