import 'package:di_cqur/domain/entities/audit_log_entity.dart';

abstract class AuditLogState {
  final String? lastUpdatedPhone;
  AuditLogState({this.lastUpdatedPhone});
}

class AuditLogInitial extends AuditLogState {}

class AuditLogLoading extends AuditLogState {
  AuditLogLoading({super.lastUpdatedPhone});
}

class AuditLogLoaded extends AuditLogState {
  final List<AuditLogEntity> logs;

  AuditLogLoaded(this.logs, {super.lastUpdatedPhone});
}

class AuditLogError extends AuditLogState {
  final String message;

  AuditLogError(this.message, {super.lastUpdatedPhone});
}
