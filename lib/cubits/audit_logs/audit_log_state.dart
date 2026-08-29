part of 'audit_log_cubit.dart';

abstract class AuditLogState {
  final String? lastUpdatedPhone;
  AuditLogState({this.lastUpdatedPhone});
}

class AuditLogInitial extends AuditLogState {}

class AuditLogLoading extends AuditLogState {
  AuditLogLoading({super.lastUpdatedPhone});
}

class AuditLogLoaded extends AuditLogState {
  final List<AuditLogModel> logs;
  AuditLogLoaded(this.logs, {super.lastUpdatedPhone});
}

class AuditLogError extends AuditLogState {
  final String message;
  AuditLogError(this.message, {super.lastUpdatedPhone});
}
