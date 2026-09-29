import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final int? id;
  final String name;
  final String email;
  final String userId;
  final String phoneNo;
  final String company;
  final String address;
  final String password;

  const UserEntity({
    this.id,
    required this.name,
    required this.email,
    required this.userId,
    required this.phoneNo,
    required this.company,
    required this.address,
    required this.password,
  });

  @override
  List<Object?> get props => [
    id,
    name,
    email,
    userId,
    phoneNo,
    company,
    address,
    password,
  ];
}
