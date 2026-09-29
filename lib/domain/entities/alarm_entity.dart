import 'package:equatable/equatable.dart';

class AlarmEntity extends Equatable {
  final int? id;
  final String phoneNumber;
  final String alertType;
  final DateTime dateTime;
  final String operator;
  final String eventType;
  final String message;
  final int isAcknowledged;
  final String isRequestReset;

  const AlarmEntity({
    this.id,
    required this.phoneNumber,
    required this.alertType,
    required this.dateTime,
    required this.operator,
    required this.eventType,
    required this.message,
    this.isAcknowledged = 0,
    this.isRequestReset = '',
  });

  bool get isUnread => isAcknowledged == 0;

  @override
  List<Object?> get props => [
    id,
    phoneNumber,
    alertType,
    dateTime,
    operator,
    eventType,
    message,
    isAcknowledged,
    isRequestReset,
  ];
}
