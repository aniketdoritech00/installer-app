import 'package:intl/intl.dart';

class SyncLogModel {
  final int? id;
  final String userId;
  final String? simNumber;
  final String activity_date;
  final String activity_time;
  final int value;
  final int? createdAt;

  SyncLogModel({
    this.id,
    this.simNumber,
    required this.activity_date,
    required this.activity_time,
    required this.userId,
    required this.value,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'panel_sim_number':simNumber,
      'user_id': userId,
      // Splitting DateTime into the table's specific formats
      'activity_date': activity_date,
      'activity_time': activity_time,
      'value': value,
      // Using current time if createdAt is null
      'created_at': createdAt ?? DateTime.now().millisecondsSinceEpoch,
    };
  }

  factory SyncLogModel.fromMap(Map<String, dynamic> map) {

    return SyncLogModel(
      id: map['id'],
      simNumber: map['panel_sim_number'],
      userId: map['user_id'],
      activity_date: 'activity_date',
      activity_time: 'activity_time',
      value: map['value'],
      createdAt: map['created_at'],
    );
  }
}