part of 'command_log_cubit.dart';

abstract class CommandLogState {}

class CommandLogInitial extends CommandLogState {}

class CommandLogLoading extends CommandLogState {}

class CommandLogLoaded extends CommandLogState {
  final List<CommandLog> logs;
  CommandLogLoaded(this.logs);
}

class CommandLogError extends CommandLogState {
  final String message;
  CommandLogError(this.message);
}
