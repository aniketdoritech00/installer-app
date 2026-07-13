part of 'sync_log_cubit.dart';

@immutable
sealed class SyncLogState {}

final class SyncLogInitial extends SyncLogState {}

class SyncLogLoading extends SyncLogState {}

class SyncLogLoaded extends SyncLogState {
  final List<SyncLogModel> data;
  SyncLogLoaded(this.data);
}

class SyncLogError extends SyncLogState {
  final String message;
  SyncLogError(this.message);
}
