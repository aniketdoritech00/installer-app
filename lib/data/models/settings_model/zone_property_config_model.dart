class ZonePropertyConfigModel {
  final int? id;
  final int siteId;
  final int zoneIndex;
  final int? zoneMode;      // wired zone mode code, null = '*' unset
  final int? rfZoneMode;    // RF zone mode code, null = '*' unset
  final int? responseTime;  // wired response time code, null = '*' unset
  final int? zoneType;      // wired zone type code, null = '*' unset
  final int? rfZoneType;    // RF zone type code, null = '*' unset

  ZonePropertyConfigModel({
    this.id,
    required this.siteId,
    required this.zoneIndex,
    this.zoneMode,
    this.rfZoneMode,
    this.responseTime,
    this.zoneType,
    this.rfZoneType,
  });

  factory ZonePropertyConfigModel.fromMap(Map<String, dynamic> map) {
    return ZonePropertyConfigModel(
      id: map['id'] as int?,
      siteId: map['site_id'] is int
          ? map['site_id']
          : int.tryParse(map['site_id']?.toString() ?? '') ?? 0,
      zoneIndex: map['zone_index'] is int
          ? map['zone_index']
          : int.tryParse(map['zone_index']?.toString() ?? '') ?? 0,
      zoneMode: map['zone_mode'] as int?,
      rfZoneMode: map['rf_zone_mode'] as int?,
      responseTime: map['response_time'] as int?,
      zoneType: map['zone_type'] as int?,
      rfZoneType: map['rf_zone_type'] as int?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'site_id': siteId,
      'zone_index': zoneIndex,
      'zone_mode': zoneMode,
      'rf_zone_mode': rfZoneMode,
      'response_time': responseTime,
      'zone_type': zoneType,
      'rf_zone_type': rfZoneType,
    };
  }

  ZonePropertyConfigModel copyWith({
    int? zoneMode,
    int? rfZoneMode,
    int? responseTime,
    int? zoneType,
    int? rfZoneType,
    bool clearZoneMode = false,
    bool clearRfZoneMode = false,
    bool clearResponseTime = false,
    bool clearZoneType = false,
    bool clearRfZoneType = false,
  }) {
    return ZonePropertyConfigModel(
      id: id,
      siteId: siteId,
      zoneIndex: zoneIndex,
      zoneMode: clearZoneMode ? null : (zoneMode ?? this.zoneMode),
      rfZoneMode: clearRfZoneMode ? null : (rfZoneMode ?? this.rfZoneMode),
      responseTime:
      clearResponseTime ? null : (responseTime ?? this.responseTime),
      zoneType: clearZoneType ? null : (zoneType ?? this.zoneType),
      rfZoneType:
      clearRfZoneType ? null : (rfZoneType ?? this.rfZoneType),
    );
  }
}


// class ZonePropertyConfigModel {
//   final int? id;
//   final int siteId;
//   final int zoneIndex;
//   final int? zoneMode;      // wired zone mode code, null = '*' unset
//   final int? rfZoneMode;    // RF zone mode code, null = '*' unset
//   final int? responseTime;  // wired response time code, null = '*' unset
//   final int? zoneType;      // zone type code (shared wired/RF), null = '*' unset
//   final int? rfZoneType;
//
//   ZonePropertyConfigModel({
//     this.id,
//     required this.siteId,
//     required this.zoneIndex,
//     this.zoneMode,
//     this.rfZoneMode,
//     this.responseTime,
//     this.zoneType,
//     this.rfZoneType,
//   });
//
//   factory ZonePropertyConfigModel.fromMap(Map<String, dynamic> map) {
//     return ZonePropertyConfigModel(
//       id: map['id'] as int?,
//       siteId: map['site_id'] is int
//           ? map['site_id']
//           : int.tryParse(map['site_id']?.toString() ?? '') ?? 0,
//       zoneIndex: map['zone_index'] is int
//           ? map['zone_index']
//           : int.tryParse(map['zone_index']?.toString() ?? '') ?? 0,
//       zoneMode: map['zone_mode'] as int?,
//       rfZoneMode: map['rf_zone_mode'] as int?,
//       responseTime: map['response_time'] as int?,
//       zoneType: map['zone_type'] as int?,
//       rfZoneType: map['rf_zone_type'] as int?,
//     );
//   }
//
//   Map<String, dynamic> toMap() {
//     return {
//       if (id != null) 'id': id,
//       'site_id': siteId,
//       'zone_index': zoneIndex,
//       'zone_mode': zoneMode,
//       'rf_zone_mode': rfZoneMode,
//       'response_time': responseTime,
//       'zone_type': zoneType,
//       'rf_zone_type': rfZoneType,
//     };
//   }
//
//   ZonePropertyConfigModel copyWith({
//     int? zoneMode,
//     int? rfZoneMode,
//     int? responseTime,
//     int? zoneType,
//     int? rfZoneType,
//     bool clearZoneMode = false,
//     bool clearRfZoneMode = false,
//     bool clearResponseTime = false,
//     bool clearZoneType = false,
//     bool clearRfZoneType = false,
//
//
//   }) {
//     return ZonePropertyConfigModel(
//       id: id,
//       siteId: siteId,
//       zoneIndex: zoneIndex,
//       rfZoneType: clearRfZoneType ? null : (rfZoneType ?? this.rfZoneType),
//       zoneMode: clearZoneMode ? null : (zoneMode ?? this.zoneMode),
//       rfZoneMode: clearRfZoneMode ? null : (rfZoneMode ?? this.rfZoneMode),
//       responseTime:
//       clearResponseTime ? null : (responseTime ?? this.responseTime),
//       zoneType: clearZoneType ? null : (zoneType ?? this.zoneType),
//     );
//   }
// }