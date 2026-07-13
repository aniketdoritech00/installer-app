
class AuditLogModel {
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

  AuditLogModel({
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

  Map<String, dynamic> toMap() => {
    'id': id,
    'timestamp': timestamp,
    'site_id': siteId,
    'site_name': siteName,
    'user_id': userId,
    'user_name': userName,
    'sms_command_text': smsCommandText,
    'sms_response_text': smsResponseText,
    'command_status': commandStatus,
    'action_type': action,
    'remark': remark,
  };

  factory AuditLogModel.fromMap(Map<String, dynamic> map) {
    return AuditLogModel(
      id: map['id'],
      timestamp: map['timestamp'] ?? DateTime.now().toIso8601String(),
      siteId: map['site_id'],
      siteName: map['site_name'],
      userId: map['user_id'],
      userName: map['user_name'],
      smsCommandText: map['sms_command_text'] ?? '',
      smsResponseText: map['sms_response_text'] ?? '',
      commandStatus: map['command_status'],
      action: map['action_type'],
      remark: map['remark'] ?? '',
    );
  }
}