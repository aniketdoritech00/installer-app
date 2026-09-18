class DeviceStatus {
  final int? userId;
  final String phoneNo;
  final String mainsPower;
  final String solarPower;
  final String battery;
  final String signal;
  final String systemStatus;
  final String wiredStatus;
  final String rfStatus;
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
    required this.wiredStatus,
    required this.rfStatus,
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
        'wired_status': wiredStatus,
        'rf_status': rfStatus,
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
      wiredStatus: map['wired_status'] ?? '',
      rfStatus: map['rf_status'] ?? '',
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
      wiredStatus: '',
      rfStatus: '',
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
    "wired status": "",
    "rf status": "",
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
    final value = parts.length > 1 ? parts.sublist(1).join(":").trim() : "";

    // Support flexible keys
    if (key.contains("mains")) data["mains power"] = value;
    else if (key.contains("solar")) data["solar power"] = value;
    else if (key.contains("battery")) data["battery"] = value;
    else if (key.contains("signal")) data["signal"] = value;
    else if (key == "system") {
      // Clean status: extract ARMED/DISARMED even if followed by garbage like ":jbdsb"
      final upperVal = value.toUpperCase();
      if (upperVal.contains("DISARMED") || upperVal.contains("DISARM")) {
        data["system"] = "DISARMED";
      } else if (upperVal.contains("ARMED") || upperVal.contains("ARM")) {
        data["system"] = "ARMED";
      } else {
        data["system"] = value;
      }
    }
    else if (key.contains("wired") && key.contains("status")) data["wired status"] = value;
    else if (key.contains("rf") && key.contains("status")) data["rf status"] = value;
    else if (key.contains("wired") && key.contains("alarm")) data["wired alarm"] = value;
    else if (key.contains("rf") && key.contains("alarm")) data["rf alarm"] = value;
    else if (key.contains("ext") && key.contains("alarm")) data["ext alarm"] = value;
  }

  var systemVal = data["system"] ?? "";
  var wiredS = data["wired status"] ?? "";
  var rfS = data["rf status"] ?? "";

  // Fallback: If "system" contains comma separated Wired/RF status
  if (wiredS.isEmpty && rfS.isEmpty && systemVal.isNotEmpty) {
    final parts = systemVal.split(',');
    for (var p in parts) {
      final up = p.trim().toUpperCase();
      if (up.contains("WIRED")) {
        wiredS = p.trim().replaceFirst(RegExp(r'WIRED', caseSensitive: false), '').replaceFirst(':', '').trim();
      } else if (up.contains("RF")) {
        rfS = p.trim().replaceFirst(RegExp(r'RF', caseSensitive: false), '').replaceFirst(':', '').trim();
      }
    }
  }

  return DeviceStatus(
    userId: userId,
    phoneNo: phoneNo,
    mainsPower: data["mains power"] ?? "",
    solarPower: data["solar power"] ?? "",
    battery: data["battery"] ?? "",
    signal: data["signal"] ?? "",
    systemStatus: systemVal,
    wiredStatus: wiredS,
    rfStatus: rfS,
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
