class ZoneSetting {
  final int? id;
  final String simNumber;
  final int index;
   String name;
   bool enabled;

  ZoneSetting({
    this.id,
    required this.simNumber,
    required this.index,
    required this.name,
    required this.enabled,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sim_number': simNumber,
      'zone_index': index,
      'zone_name': name,
      'enabled': enabled ? 1 : 0,
    };
  }

  factory ZoneSetting.fromMap(Map<String, dynamic> map) {
    return ZoneSetting(
      id: map['id'],
      simNumber: map['sim_number'],
      index: map['zone_index'],
      name: map['zone_name'],
      enabled: map['enabled'] == 1,
    );
  }
}
