import 'package:equatable/equatable.dart';

class AuditLogEntity extends Equatable {
  final int? id;
  final String timestamp;
  final int? siteId;
  final String siteName;
  final int? userId;
  final String userName;
  final String smsCommandText;
  final String smsResponseText;
  final String commandStatus;
  final String action;
  final String remark;

  const AuditLogEntity({
    this.id,
    required this.timestamp,
    this.siteId,
    required this.siteName,
    this.userId,
    required this.userName,
    required this.smsCommandText,
    required this.smsResponseText,
    required this.commandStatus,
    required this.action,
    required this.remark,
  });

  @override
  List<Object?> get props => [
        id,
        timestamp,
        siteId,
        siteName,
        userId,
        userName,
        smsCommandText,
        smsResponseText,
        commandStatus,
        action,
        remark,
      ];
}
