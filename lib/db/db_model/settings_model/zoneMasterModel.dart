class ZoneMasterModel {
  final int? id;
  final int? siteId;
  final int? zoneIndex;
  final String? zoneName;
  final String? zoneMessage;
  final String? zoneLabel;
  final bool? isActive;

  ZoneMasterModel({
    this.id,
    this.siteId,
    this.zoneIndex,
    this.zoneName,
    this.zoneMessage,
    this.zoneLabel,
    this.isActive,
  });

  factory ZoneMasterModel.fromMap(Map<String, dynamic> map) {
    return ZoneMasterModel(
      id: map['id'] as int?,
      siteId: map['site_id'] is int
          ? map['site_id']
          : int.tryParse(map['site_id']?.toString() ?? '') ?? 0,
      zoneIndex: map['zone_index'] is int
          ? map['zone_index']
          : int.tryParse(map['zone_index']?.toString() ?? ''),

      zoneMessage: map['zone_message']?.toString(),
      zoneName: map['zone_name']?.toString(),
      zoneLabel: map['zone_label']?.toString(),

      ///  Proper nullable handling
      isActive: map['is_active'] == null ? null : map['is_active'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'site_id': siteId,
      'zone_index': zoneIndex,
      'zone_name': zoneName,
      'zone_label': zoneLabel,
      'zone_message': zoneMessage,
      ///  Safe nullable write
      'is_active': isActive == null ? null : (isActive! ? 1 : 0),
    };
  }

  ZoneMasterModel copyWith({bool? isActive, String? zoneLabel , String? zoneMessage}) {
    return ZoneMasterModel(
      id: id,
      siteId: siteId,
      zoneIndex: zoneIndex,
      zoneName: zoneName,
      zoneMessage: zoneMessage?? this.zoneMessage,
      zoneLabel: zoneLabel ?? this.zoneLabel,
      isActive: isActive ?? this.isActive,
    );
  }
}

// class ZoneLabelModel {
//   final String? simNumber;
//   final int userId;
//   final String zoneName;
//   final String zoneLabel;
//
//   ZoneLabelModel({
//     this.simNumber,
//     required this.userId,
//     required this.zoneName,
//     required this.zoneLabel,
//   });
//
//   factory ZoneLabelModel.fromMap(Map<String, dynamic> map) {
//     return ZoneLabelModel(
//       simNumber: map['panel_sim_number']?.toString() ?? '',
//       userId: map['user_id'] is int
//           ? map['user_id']
//           : int.tryParse(map['user_id']?.toString() ?? '') ?? 0,
//       zoneName: map['zone_name'] as String,
//       zoneLabel: map['zone_label'] as String,
//     );
//   }
//
//   Map<String, dynamic> toMap() {
//     return {
//       'panel_sim_number':simNumber,
//       'user_id': userId,
//       'zone_name': zoneName,
//       'zone_label': zoneLabel,
//     };
//   }
// }
