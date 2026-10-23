class SyncLogModel {
  final int? id;
  final String userId;
  final String? simNumber;
  final String activityDate;
  final String activityTime;
  final int value;
  final int? createdAt;

  SyncLogModel({
    this.id,
    this.simNumber,
    required this.activityDate,
    required this.activityTime,
    required this.userId,
    required this.value,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'panel_sim_number': simNumber,
      'user_id': userId,
      'activity_date': activityDate,
      'activity_time': activityTime,
      'value': value,
      'created_at': createdAt ?? DateTime.now().millisecondsSinceEpoch,
    };
  }

  factory SyncLogModel.fromMap(Map<String, dynamic> map) {
    return SyncLogModel(
      id: map['id'],
      simNumber: map['panel_sim_number'],
      userId: map['user_id'],
      activityDate: 'activity_date',
      activityTime: 'activity_time',
      value: map['value'],
      createdAt: map['created_at'],
    );
  }
}
