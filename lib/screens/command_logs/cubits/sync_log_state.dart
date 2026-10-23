part of 'sync_log_cubit.dart';

@immutable
abstract class SyncLogState {}

class SyncLogInitial extends SyncLogState {}

class SyncLogLoading extends SyncLogState {}

class SyncLogLoaded extends SyncLogState {
  final List<SyncLogModel> list;
  SyncLogLoaded(this.list);
}

class SyncLogError extends SyncLogState {
  final String message;
  SyncLogError(this.message);
}
