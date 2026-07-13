class AppSetting {
  final String key;
  final String value;

  AppSetting({
    required this.key,
    required this.value,
  });

  Map<String, dynamic> toMap() {
    return {
      'key': key,
      'value': value,
    };
  }

  factory AppSetting.fromMap(Map<String, dynamic> map) {
    return AppSetting(
      key: map['key'],
      value: map['value'],
    );
  }
}
