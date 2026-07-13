class DeviceStatus {
  final int? userId;
  final String phoneNo;
  final String mainsPower;
  final String solarPower;
  final String battery;
  final String signal;
  final String systemStatus;
  final String wiredAlarm;
  final String rfAlarm;
  final String extAlarm;
  final String receivedAt;

  DeviceStatus({
     this.userId,
    required this.phoneNo,
    required this.mainsPower,
    required this.solarPower,
    required this.battery,
    required this.signal,
    required this.systemStatus,
    required this.wiredAlarm,
    required this.rfAlarm,
    required this.extAlarm,
    required this.receivedAt,
  });

  Map<String, dynamic> toMap() => {
    'user_id': userId,
    'phone_no': phoneNo,
    'mains_power': mainsPower,
    'solar_power': solarPower,
    'battery': battery,
    'signal': signal,
    'system_status': systemStatus,
    'wired_alarm': wiredAlarm,
    'rf_alarm': rfAlarm,
    'ext_alarm': extAlarm,
    'received_at': receivedAt,
  };
  factory DeviceStatus.fromMap(Map<String, dynamic> map) {
    return DeviceStatus(
      userId: map['user_id'] ?? 0,
      phoneNo: map['phone_no'] ?? '',
      mainsPower: map['mains_power'] ?? '',
      solarPower: map['solar_power'] ?? '',
      battery: map['battery'] ?? '',
      signal: map['signal'] ?? '',
      systemStatus: map['system_status'] ?? '',
      wiredAlarm: map['wired_alarm'] ?? '',
      rfAlarm: map['rf_alarm'] ?? '',
      extAlarm: map['ext_alarm'] ?? '',
      receivedAt: map['received_at'] ?? '',
    );
  }

  factory DeviceStatus.empty() {
    return DeviceStatus(
      userId: null,
      phoneNo: '',
      mainsPower: '',
      solarPower: '',
      battery: '',
      signal: '',
      systemStatus: '',
      wiredAlarm: '',
      rfAlarm: '',
      extAlarm: '',
      receivedAt: '',
    );
  }

}
DeviceStatus parseSmsResponse(
    int userId,
    String phoneNo,
    String body,
    ) {
  final lines = body.split('\n');

  /// Map to store parsed values
  final Map<String, String> data = {
    "mains power": "",
    "solar power": "",
    "battery": "",
    "signal": "",
    "system": "",
    "wired alarm": "",
    "rf alarm": "",
    "ext alarm": "",
  };

  for (var line in lines) {
    line = line.trim();

    if (!line.contains(":")) continue;

    final parts = line.split(":");

    if (parts.isEmpty) continue;

    final key = parts[0].trim().toLowerCase();

    /// Join rest in case ":" appears in value
    final value = parts.length > 1
        ? parts.sublist(1).join(":").trim()
        : "";

    if (data.containsKey(key)) {
      data[key] = value;
    }
  }

  return DeviceStatus(
    userId: userId,
    phoneNo: phoneNo,
    mainsPower: data["mains power"] ?? "",
    solarPower: data["solar power"] ?? "",
    battery: data["battery"] ?? "",
    signal: data["signal"] ?? "",
    systemStatus: data["system"] ?? "",
    wiredAlarm: data["wired alarm"] ?? "",
    rfAlarm: data["rf alarm"] ?? "",
    extAlarm: data["ext alarm"] ?? "",
    receivedAt: DateTime.now().toIso8601String(),
  );
}
//
// DeviceStatus parseSmsResponse(
//     int userId,
//     String phoneNo,
//     String body,
//     ) {
//   String getValue(String key) {
//     final match = RegExp(
//       '$key\\s*:\\s*(.*)',
//       caseSensitive: false,
//     ).firstMatch(body);
//     return match?.group(1)?.trim() ?? "";
//   }
//
//   return DeviceStatus(
//     userId: userId, // 👈 PASS HERE
//     phoneNo: phoneNo,
//     mainsPower: getValue("Mains Power"),
//     solarPower: getValue("Solar Power"),
//     battery: getValue("Battery"),
//     signal: getValue("Signal"),
//     systemStatus: getValue("System"),
//     wiredAlarm: getValue("Wired Alarm"),
//     rfAlarm: getValue("RF Alarm"),
//     extAlarm: getValue("Ext Alarm"),
//     receivedAt: DateTime.now().toIso8601String(),
//   );
// }
//
