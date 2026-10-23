import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';

abstract class ICommandRepository {
  /// Enqueues a command or returns the active command ID if already queued/waiting.
  Future<PendingCommand> enqueue({
    required int panelId,
    required String command,
    required CommandKey commandKey,
    int? maxAttempts,
    int priority = 0,
  });

  /// Watches status changes for a specific command ID.
  Stream<PendingCommand?> watchCommand(int commandId);

  /// Watches all pending/recent commands for a panel.
  Stream<List<PendingCommand>> watchPanelCommands(int panelId);

  /// Gets the currently active command (WAITING) for a panel if any.
  Future<PendingCommand?> getActiveCommandForPanel(int panelId);

  /// Gets the next QUEUED command for a panel ordered by priority DESC, created_at ASC.
  Future<PendingCommand?> getNextQueuedCommandForPanel(int panelId);

  /// Gets a command by its ID.
  Future<PendingCommand?> getCommandById(int id);

  /// Gets the global active command across all panels.
  Future<PendingCommand?> getGlobalActiveCommand();

  /// Watches the global active command.
  Stream<PendingCommand?> watchGlobalActiveCommand();

  /// Gets all active commands across all panels.
  Future<List<PendingCommand>> getAllActiveCommands();

  /// Updates status and metadata of a command. Returns true if updated.
  Future<bool> updateCommandStatus({
    required int id,
    required CommandStatus status,
    int? attempt,
    int? lastSentAt,
    int? deadlineAt,
    int? resolvedAt,
    CommandStatus? expectedCurrentStatus,
  });

  /// Cancels all active commands for a panel.
  Future<int> cancelPanelCommands(int panelId);

  /// Force a stream notification refresh.
  void notifyListeners();
}
