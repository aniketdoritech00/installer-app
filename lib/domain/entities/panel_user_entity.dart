import 'package:equatable/equatable.dart';

class PanelUserEntity extends Equatable {
  final int? id;
  final String? userId;
  final String panelSimNumber;
  final String name;
  final String phoneNo;
  final String userType;
  final int userTypeIndex;
  final String receiverGroup;
  final String createdAt;
  final int? panelCode;

  const PanelUserEntity({
    this.id,
    this.userId,
    required this.panelSimNumber,
    required this.name,
    required this.phoneNo,
    this.userType = 'Master',
    this.userTypeIndex = 0,
    this.receiverGroup = 'Group 1',
    required this.createdAt,
    this.panelCode,
  });

  @override
  List<Object?> get props => [
    id,
    userId,
    panelSimNumber,
    name,
    phoneNo,
    userType,
    userTypeIndex,
    receiverGroup,
    createdAt,
    panelCode,
  ];
}
