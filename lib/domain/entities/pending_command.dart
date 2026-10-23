import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';

class PendingCommand {
  final int? id;
  final int panelId;
  final String command;
  final CommandKey commandKey;
  final CommandStatus status;
  final int attempt;
  final int maxAttempts;
  final int priority;
  final int? lastSentAt;
  final int? deadlineAt;
  final int createdAt;
  final int? resolvedAt;

  const PendingCommand({
    this.id,
    required this.panelId,
    required this.command,
    required this.commandKey,
    required this.status,
    this.attempt = 0,
    this.maxAttempts = 3,
    this.priority = 0,
    this.lastSentAt,
    this.deadlineAt,
    required this.createdAt,
    this.resolvedAt,
  });

  PendingCommand copyWith({
    int? id,
    int? panelId,
    String? command,
    CommandKey? commandKey,
    CommandStatus? status,
    int? attempt,
    int? maxAttempts,
    int? priority,
    int? lastSentAt,
    int? deadlineAt,
    int? createdAt,
    int? resolvedAt,
  }) {
    return PendingCommand(
      id: id ?? this.id,
      panelId: panelId ?? this.panelId,
      command: command ?? this.command,
      commandKey: commandKey ?? this.commandKey,
      status: status ?? this.status,
      attempt: attempt ?? this.attempt,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      priority: priority ?? this.priority,
      lastSentAt: lastSentAt ?? this.lastSentAt,
      deadlineAt: deadlineAt ?? this.deadlineAt,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}
