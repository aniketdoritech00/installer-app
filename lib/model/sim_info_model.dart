class SimInfoModel {
  final int subId;
  final int slotIndex;
  final String carrierName;
  final String displayName;
  final String phoneNumber; // may be empty if carrier didn't provision it

  SimInfoModel({
    required this.subId,
    required this.slotIndex,
    required this.carrierName,
    required this.displayName,
    required this.phoneNumber,
  });

  factory SimInfoModel.fromMap(Map<String, dynamic> map) {
    return SimInfoModel(
      subId: map['subId'] as int,
      slotIndex: map['slotIndex'] as int,
      carrierName: map['carrierName'] as String? ?? 'Unknown',
      displayName: map['displayName'] as String? ?? 'SIM',
      phoneNumber: (map['phoneNumber'] as String?)?.trim() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'subId': subId,
      'slotIndex': slotIndex,
      'carrierName': carrierName,
      'displayName': displayName,
      'phoneNumber': phoneNumber,
    };
  }

  bool get hasPhoneNumber => phoneNumber.isNotEmpty;

  String get label => hasPhoneNumber
      ? '$displayName ($carrierName) — $phoneNumber'
      : '$displayName ($carrierName)';

  @override
  String toString() =>
      'SimInfoModel(subId: $subId, slotIndex: $slotIndex, carrier: $carrierName, '
          'display: $displayName, number: ${hasPhoneNumber ? phoneNumber : "N/A"})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is SimInfoModel && runtimeType == other.runtimeType && subId == other.subId;

  @override
  int get hashCode => subId.hashCode;
}