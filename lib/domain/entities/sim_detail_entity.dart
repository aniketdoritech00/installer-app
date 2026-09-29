import 'package:equatable/equatable.dart';

class SimDetailEntity extends Equatable {
  final int? id;
  final int userId;
  final int? subscriptionId;
  final String carrier;
  final String? number;
  final int? slot;

  const SimDetailEntity({
    this.id,
    required this.userId,
    required this.carrier,
    this.subscriptionId,
    this.number,
    this.slot,
  });

  @override
  List<Object?> get props => [id, userId, subscriptionId, carrier, number, slot];
}
