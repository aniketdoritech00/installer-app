class SimDetailModel {
  final int? id;
  final int userId;
  final int? subscriptionId;
  final String carrier;
  final String? number;
  final int? slot;

  SimDetailModel({
    this.id,
    required this.userId,
    required this.carrier,
    this.subscriptionId,
    this.number,
    this.slot,
  });

  /// 🔹 Convert Model → DB Map
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'subscription_id': subscriptionId,
      'carrier': carrier,
      'number': number,
      'slot': slot,
    };
  }

  /// 🔹 Convert DB Map → Model
  factory SimDetailModel.fromMap(Map<String, dynamic> map) {
    return SimDetailModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      subscriptionId: map['subscription_id'] as int?,
      carrier: map['carrier'] as String,
      number: map['number'] as String?,
      slot: map['slot'] as int?,
    );
  }

  /// 🔹 Copy helper (useful for update)
  SimDetailModel copyWith({
    int? id,
    int? userId,
    int? subscriptionId,
    String? carrier,
    String? number,
    int? slot,
  }) {
    return SimDetailModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subscriptionId: subscriptionId ?? this.subscriptionId,
      carrier: carrier ?? this.carrier,
      number: number ?? this.number,
      slot: slot ?? this.slot,
    );
  }
}
