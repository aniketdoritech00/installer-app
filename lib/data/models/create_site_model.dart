import 'package:equatable/equatable.dart';

class SiteMasterModel extends Equatable {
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
  final int? isEnable;

  const SiteMasterModel({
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
    this.isEnable,
  });

  @override
  List<Object?> get props => [
        id,
        siteName,
        address,
        panelType,
        panelModel,
        panelUserID,
        simNumber,
        smsProtocolType,
        panelPin,
        timeZone,
        businessHours,
        contactPersonDetails,
        numberOfZone,
        createdAt,
        latitude,
        longitude,
        isEnable,
      ];

  Map<String, dynamic> toMap() => {
        'id': id,
        'site_name': siteName,
        'address': address,
        'panel_type': panelType,
        'panel_model': panelModel,
        'panel_user_id': panelUserID,
        'sim_number': simNumber,
        'sms_protocol_type': smsProtocolType,
        'panel_pin': panelPin,
        'time_zone': timeZone,
        'business_hours': businessHours,
        'contact_person_details': contactPersonDetails,
        'number_of_zone': numberOfZone,
        'created_at': createdAt,
        'latitude': latitude,
        'longitude': longitude,
        'is_enable': isEnable,
      };

  factory SiteMasterModel.fromMap(Map<String, dynamic> map) {
    return SiteMasterModel(
      id: map['id'] ?? 0,
      siteName: map['site_name'] ?? "",
      address: map['address'] ?? "",
      panelType: map['panel_type'] ?? "",
      panelModel: map['panel_model'] ?? "",
      panelUserID: map['panel_user_id'] ?? "",
      simNumber: map['sim_number'] ?? "",
      smsProtocolType: map['sms_protocol_type'] ?? "",
      panelPin: map['panel_pin'] ?? "",
      timeZone: map['time_zone'] ?? "",
      businessHours: map['business_hours'] ?? "",
      contactPersonDetails: map['contact_person_details'] ?? "",
      numberOfZone: map['number_of_zone'] ?? "",
      createdAt: map['created_at'] ?? "",
      latitude: map['latitude'] ?? 0.0,
      longitude: map['longitude'] ?? 0.0,
      isEnable: map['is_enable'] ?? 0,
    );
  }
}
