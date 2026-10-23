import 'package:equatable/equatable.dart';

class ZoneEntity extends Equatable {
  final int? id;
  final int siteId;
  final int zoneIndex;
  final String zoneName;
  final String zoneLabel;
  final String zoneRfLabel;
  final String zoneMessage;
  final bool isActive;
  final bool isRfActive;

  const ZoneEntity({
    this.id,
    required this.siteId,
    required this.zoneIndex,
    required this.zoneName,
    required this.zoneLabel,
    this.zoneRfLabel = '',
    this.zoneMessage = '',
    this.isActive = true,
    this.isRfActive = true,
  });

  @override
  List<Object?> get props => [
    id,
    siteId,
    zoneIndex,
    zoneName,
    zoneLabel,
    zoneRfLabel,
    zoneMessage,
    isActive,
    isRfActive,
  ];
}
