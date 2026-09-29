import 'package:equatable/equatable.dart';

class CommandLogEntity extends Equatable {
  final int? id;
  final int? userId;
  final String phoneNo;
  final String command;
  final String sentAt;
  final String status;

  const CommandLogEntity({
    this.id,
    this.userId,
    required this.phoneNo,
    required this.command,
    required this.sentAt,
    required this.status,
  });

  @override
  List<Object?> get props => [
    id,
    userId,
    phoneNo,
    command,
    sentAt,
    status,
  ];
}
