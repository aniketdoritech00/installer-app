enum CommandStatus {
  queued,
  waiting,
  success,
  failed,
  cancelled,
  lateSuccess;

  String toDbString() {
    switch (this) {
      case CommandStatus.queued:
        return 'queued';
      case CommandStatus.waiting:
        return 'waiting';
      case CommandStatus.success:
        return 'success';
      case CommandStatus.failed:
        return 'failed';
      case CommandStatus.cancelled:
        return 'cancelled';
      case CommandStatus.lateSuccess:
        return 'late_success';
    }
  }

  static CommandStatus fromDbString(String val) {
    switch (val.toLowerCase().trim()) {
      case 'queued':
        return CommandStatus.queued;
      case 'waiting':
        return CommandStatus.waiting;
      case 'success':
        return CommandStatus.success;
      case 'failed':
        return CommandStatus.failed;
      case 'cancelled':
        return CommandStatus.cancelled;
      case 'late_success':
      case 'latesuccess':
        return CommandStatus.lateSuccess;
      default:
        return CommandStatus.queued;
    }
  }

  bool get isActive => this == CommandStatus.queued || this == CommandStatus.waiting;
  bool get isTerminal => this == CommandStatus.success || this == CommandStatus.failed || this == CommandStatus.cancelled || this == CommandStatus.lateSuccess;
}
