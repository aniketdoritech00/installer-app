class PanelCodeWindowMap {
  final int? id;
  final String panelSimNumber;
  final int getCode;
  final int? slot0UserId;
  final int? slot1UserId;
  final int? slot2UserId;
  final int? slot3UserId;
  final int? slot4UserId;
  final String updatedAt;

  PanelCodeWindowMap({
    this.id,
    required this.panelSimNumber,
    required this.getCode,
    this.slot0UserId,
    this.slot1UserId,
    this.slot2UserId,
    this.slot3UserId,
    this.slot4UserId,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'panel_sim_number': panelSimNumber,
      'get_code': getCode,
      'slot_0_user_id': slot0UserId,
      'slot_1_user_id': slot1UserId,
      'slot_2_user_id': slot2UserId,
      'slot_3_user_id': slot3UserId,
      'slot_4_user_id': slot4UserId,
      'updated_at': updatedAt,
    };
  }

  factory PanelCodeWindowMap.fromMap(Map<String, dynamic> map) {
    return PanelCodeWindowMap(
      id: map['id'] as int?,
      panelSimNumber: map['panel_sim_number'] as String,
      getCode: map['get_code'] as int,
      slot0UserId: map['slot_0_user_id'] as int?,
      slot1UserId: map['slot_1_user_id'] as int?,
      slot2UserId: map['slot_2_user_id'] as int?,
      slot3UserId: map['slot_3_user_id'] as int?,
      slot4UserId: map['slot_4_user_id'] as int?,
      updatedAt: map['updated_at'] as String,
    );
  }

  /// Returns the 5 user IDs in slot order (nulls preserved for gaps).
  List<int?> get slotUserIds =>
      [slot0UserId, slot1UserId, slot2UserId, slot3UserId, slot4UserId];
}