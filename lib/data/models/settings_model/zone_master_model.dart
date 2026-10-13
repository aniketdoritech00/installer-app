class ZoneMasterModel {
  final int? id;
  final int? siteId;
  final int? zoneIndex;
  final String? zoneName;
  final String? zoneMessage;
  final String? zoneLabel;
  final String? zoneRfLabel;
  final bool? isActive;
  final bool? isRfActive;

  ZoneMasterModel({
    this.id,
    this.siteId,
    this.zoneIndex,
    this.zoneName,
    this.zoneMessage,
    this.zoneLabel,
    this.zoneRfLabel,
    this.isActive,
    this.isRfActive,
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
      zoneRfLabel: map['zone_rf_label']?.toString(),

      ///  Proper nullable handling
      isActive: map['is_active'] == null ? null : map['is_active'] == 1,
      isRfActive: map['is_rf_active'] == null ? null : map['is_rf_active'] == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'site_id': siteId,
      'zone_index': zoneIndex,
      'zone_name': zoneName,
      'zone_label': zoneLabel,
      'zone_rf_label': zoneRfLabel,
      'zone_message': zoneMessage,

      ///  Safe nullable write
      'is_active': isActive == null ? null : (isActive! ? 1 : 0),
      'is_rf_active': isRfActive == null ? null : (isRfActive! ? 1 : 0),
    };
  }

  ZoneMasterModel copyWith({
    int? id,
    int? siteId,
    int? zoneIndex,
    bool? isActive,
    bool? isRfActive,
    String? zoneName,
    String? zoneLabel,
    String? zoneRfLabel,
    String? zoneMessage,
  }) {
    return ZoneMasterModel(
      id: id ?? this.id,
      siteId: siteId ?? this.siteId,
      zoneIndex: zoneIndex ?? this.zoneIndex,
      zoneName: zoneName ?? this.zoneName,
      zoneMessage: zoneMessage ?? this.zoneMessage,
      zoneLabel: zoneLabel ?? this.zoneLabel,
      zoneRfLabel: zoneRfLabel ?? this.zoneRfLabel,
      isActive: isActive ?? this.isActive,
      isRfActive: isRfActive ?? this.isRfActive,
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
