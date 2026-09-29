class CommandLog {
  final int? id;
  final int? userId;
  final String phoneNo;
  final String command;
  final String sentAt;
  final String status;

  CommandLog({
    this.id,
    this.userId,
    required this.phoneNo,
    required this.command,
    required this.sentAt,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'phone_no': phoneNo,
      'command': command,
      'sent_at': sentAt,
      'status': status,
    };
  }

  factory CommandLog.fromMap(Map<String, dynamic> map) {
    return CommandLog(
      id: map['id'],
      userId: map['user_id'],
      phoneNo: map['phone_no'],
      command: map['command'],
      sentAt: map['sent_at'],
      status: map['status'],
    );
  }
}
