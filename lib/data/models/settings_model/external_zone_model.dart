class ExternalZoneModel {
  final int? id;
  final int siteId;
  final int externalZoneIndex;
  final int? zoneIndex;
  final String zoneLabel;
  final String zoneMessage;
  final String updatedAt;

  const ExternalZoneModel({
    this.id,
    required this.siteId,
    required this.externalZoneIndex,
    required this.zoneIndex,
    required this.zoneLabel,
    required this.zoneMessage,
    required this.updatedAt,
  });

  factory ExternalZoneModel.fromMap(Map<String, dynamic> map) {
    return ExternalZoneModel(
      id: map['id'] as int?,
      siteId: map['site_id'] as int,
      externalZoneIndex: map['external_zone_index'] as int,
      zoneIndex: map['zone_index'] as int?,
      zoneLabel: map['zone_label']?.toString() ?? '',
      zoneMessage: map['zone_message']?.toString() ?? '',
      updatedAt: map['updated_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'site_id': siteId,
    'external_zone_index': externalZoneIndex,
    'zone_index': zoneIndex,
    'zone_label': zoneLabel,
    'zone_message': zoneMessage,
    'updated_at': updatedAt,
  };
}
