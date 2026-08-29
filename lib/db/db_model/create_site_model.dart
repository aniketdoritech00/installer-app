class SiteMasterModel {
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

  SiteMasterModel({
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

// await db.insert(
// 'site_master',
// SiteMasterModel(
// siteName: "Delhi Warehouse",
// address: "Okhla Phase 2, Delhi",
// panelType: "security",
// panelModel: "Honeywell HX200",
// simNumber: "9212346190",
// smsProtocolType: "DIGITALS_V1",
// panelPin: "1234",
// timeZone: "IST",
// businessHours: "09:00-18:00",
// contactPersonDetails: jsonEncode([
// {
// "name": "Rohit",
// "phone": "9876543210",
// "role": "Manager"
// }
// ]),
// createdAt: DateTime.now().toIso8601String(),
// ).toMap(),
// );

// Future<List<SiteMasterModel>> getAllSites() async {
//   final db = await AppDatabase.instance.database;
//
//   final res = await db.query('site_master', orderBy: 'site_name ASC');
//
//   return res.map((e) => SiteMasterModel.fromMap(e)).toList();
// }
