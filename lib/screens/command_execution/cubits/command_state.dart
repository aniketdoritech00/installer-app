import 'package:di_cqur/domain/entities/pending_command.dart';

class CommandState {
  final PendingCommand? activeCommand;
  final bool isLoading;
  final String? errorMessage;

  const CommandState({
    this.activeCommand,
    this.isLoading = false,
    this.errorMessage,
  });

  factory CommandState.initial() => const CommandState();

  CommandState copyWith({
    PendingCommand? activeCommand,
    bool clearActiveCommand = false,
    bool? isLoading,
    String? errorMessage,
  }) {
    return CommandState(
      activeCommand: clearActiveCommand ? null : (activeCommand ?? this.activeCommand),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
