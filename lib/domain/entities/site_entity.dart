import 'package:equatable/equatable.dart';

class SiteEntity extends Equatable {
  final int? id;
  final String siteName;
  final String address;
  final String panelType;
  final String panelModel;
  final String panelUserID;
  final String simNumber;
  final String smsProtocolType;
  final String panelPin;
  final String timeZone;
  final String businessHours;
  final String contactPersonDetails;
  final String numberOfZone;
  final String createdAt;
  final double? latitude;
  final double? longitude;
  final int isEnable;

  const SiteEntity({
    this.id,
    required this.siteName,
    required this.address,
    required this.panelType,
    required this.panelModel,
    required this.panelUserID,
    required this.simNumber,
    required this.smsProtocolType,
    required this.panelPin,
    required this.timeZone,
    required this.businessHours,
    required this.contactPersonDetails,
    required this.numberOfZone,
    required this.createdAt,
    this.latitude,
    this.longitude,
    this.isEnable = 1,
  });

  bool get isActive => isEnable == 1;

  @override
  List<Object?> get props => [
    id,
    siteName,
    simNumber,
    panelUserID,
    panelPin,
    numberOfZone,
    isEnable,
  ];
}
