import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';

class PendingCommandModel extends PendingCommand {
  const PendingCommandModel({
    super.id,
    required super.panelId,
    required super.command,
    required super.commandKey,
    required super.status,
    super.attempt = 0,
    super.maxAttempts = 3,
    super.priority = 0,
    super.lastSentAt,
    super.deadlineAt,
    required super.createdAt,
    super.resolvedAt,
  });

  factory PendingCommandModel.fromMap(Map<String, dynamic> map) {
    return PendingCommandModel(
      id: map['id'] as int?,
      panelId: map['panel_id'] as int,
      command: map['command'] as String,
      commandKey: CommandKey.fromDbString(map['command_key'] as String),
      status: CommandStatus.fromDbString(map['status'] as String),
      attempt: map['attempt'] as int? ?? 0,
      maxAttempts: map['max_attempts'] as int? ?? 3,
      priority: map['priority'] as int? ?? 0,
      lastSentAt: map['last_sent_at'] as int?,
      deadlineAt: map['deadline_at'] as int?,
      createdAt: map['created_at'] as int,
      resolvedAt: map['resolved_at'] as int?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'panel_id': panelId,
      'command': command,
      'command_key': commandKey.toDbString(),
      'status': status.toDbString(),
      'attempt': attempt,
      'max_attempts': maxAttempts,
      'priority': priority,
      'last_sent_at': lastSentAt,
      'deadline_at': deadlineAt,
      'created_at': createdAt,
      'resolved_at': resolvedAt,
    };
  }

  factory PendingCommandModel.fromEntity(PendingCommand entity) {
    return PendingCommandModel(
      id: entity.id,
      panelId: entity.panelId,
      command: entity.command,
      commandKey: entity.commandKey,
      status: entity.status,
      attempt: entity.attempt,
      maxAttempts: entity.maxAttempts,
      priority: entity.priority,
      lastSentAt: entity.lastSentAt,
      deadlineAt: entity.deadlineAt,
      createdAt: entity.createdAt,
      resolvedAt: entity.resolvedAt,
    );
  }
}
