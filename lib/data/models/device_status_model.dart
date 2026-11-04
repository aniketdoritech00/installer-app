/// Represents the latest health/status snapshot received from a device panel.
class DeviceStatus {
  final int? userId;
  final String phoneNo;
  final String mainsPower;
  final String solarPower;
  final String battery;
  final String signal;
  final String systemStatus;
  final String silenceStatus;
  final String hooterStatus;
  final String hooterStatusReportedAt;
  final String fireSystem;
  final String wiredZone;
  final String rfZone;
  final String wiredStatus;
  final String rfStatus;
  final String wiredAlarm;
  final String rfAlarm;
  final String extAlarm;
  final String receivedAt;

  const DeviceStatus({
    this.userId,
    required this.phoneNo,
    required this.mainsPower,
    required this.solarPower,
    required this.battery,
    required this.signal,
    required this.systemStatus,
    this.silenceStatus = '',
    this.hooterStatus = '',
    this.hooterStatusReportedAt = '',
    this.fireSystem = '',
    this.wiredZone = '',
    this.rfZone = '',
    required this.wiredStatus,
    required this.rfStatus,
    required this.wiredAlarm,
    required this.rfAlarm,
    required this.extAlarm,
    required this.receivedAt,
  });

  factory DeviceStatus.fromMap(Map<String, dynamic> map) {
    return DeviceStatus(
      userId: map['user_id'] ?? 0,
      phoneNo: map['phone_no'] ?? '',
      mainsPower: map['mains_power'] ?? '',
      solarPower: map['solar_power'] ?? '',
      battery: map['battery'] ?? '',
      signal: map['signal'] ?? '',
      systemStatus: map['system_status'] ?? '',
      silenceStatus: map['silence_status'] ?? '',
      hooterStatus: map['hooter_status'] ?? '',
      hooterStatusReportedAt: map['hooter_status_reported_at'] ?? '',
      fireSystem: map['fire_system'] ?? '',
      wiredZone: map['wired_zone'] ?? '',
      rfZone: map['rf_zone'] ?? '',
      wiredStatus: map['wired_status'] ?? '',
      rfStatus: map['rf_status'] ?? '',
      wiredAlarm: map['wired_alarm'] ?? '',
      rfAlarm: map['rf_alarm'] ?? '',
      extAlarm: map['ext_alarm'] ?? '',
      receivedAt: map['received_at'] ?? '',
    );
  }

  factory DeviceStatus.empty() => const DeviceStatus(
        phoneNo: '',
        mainsPower: '',
        solarPower: '',
        battery: '',
        signal: '',
        systemStatus: '',
        silenceStatus: '',
        hooterStatus: '',
        fireSystem: '',
        wiredZone: '',
        rfZone: '',
        wiredStatus: '',
        rfStatus: '',
        wiredAlarm: '',
        rfAlarm: '',
        extAlarm: '',
        receivedAt: '',
      );

  Map<String, dynamic> toMap() => {
        'user_id': userId,
        'phone_no': phoneNo,
        'mains_power': mainsPower,
        'solar_power': solarPower,
        'battery': battery,
        'signal': signal,
        'system_status': systemStatus,
        'silence_status': silenceStatus,
        'hooter_status': hooterStatus,
        'hooter_status_reported_at': hooterStatusReportedAt,
        'fire_system': fireSystem,
        'wired_zone': wiredZone,
        'rf_zone': rfZone,
        'wired_status': wiredStatus,
        'rf_status': rfStatus,
        'wired_alarm': wiredAlarm,
        'rf_alarm': rfAlarm,
        'ext_alarm': extAlarm,
        'received_at': receivedAt,
      };

  DeviceStatus copyWith({
    int? userId,
    String? phoneNo,
    String? mainsPower,
    String? solarPower,
    String? battery,
    String? signal,
    String? systemStatus,
    String? silenceStatus,
    String? hooterStatus,
    String? hooterStatusReportedAt,
    String? fireSystem,
    String? wiredZone,
    String? rfZone,
    String? wiredStatus,
    String? rfStatus,
    String? wiredAlarm,
    String? rfAlarm,
    String? extAlarm,
    String? receivedAt,
  }) {
    return DeviceStatus(
      userId: userId ?? this.userId,
      phoneNo: phoneNo ?? this.phoneNo,
      mainsPower: mainsPower ?? this.mainsPower,
      solarPower: solarPower ?? this.solarPower,
      battery: battery ?? this.battery,
      signal: signal ?? this.signal,
      systemStatus: systemStatus ?? this.systemStatus,
      silenceStatus: silenceStatus ?? this.silenceStatus,
      hooterStatus: hooterStatus ?? this.hooterStatus,
      hooterStatusReportedAt:
          hooterStatusReportedAt ?? this.hooterStatusReportedAt,
      fireSystem: fireSystem ?? this.fireSystem,
      wiredZone: wiredZone ?? this.wiredZone,
      rfZone: rfZone ?? this.rfZone,
      wiredStatus: wiredStatus ?? this.wiredStatus,
      rfStatus: rfStatus ?? this.rfStatus,
      wiredAlarm: wiredAlarm ?? this.wiredAlarm,
      rfAlarm: rfAlarm ?? this.rfAlarm,
      extAlarm: extAlarm ?? this.extAlarm,
      receivedAt: receivedAt ?? this.receivedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DeviceStatus &&
        other.userId == userId &&
        other.phoneNo == phoneNo &&
        other.mainsPower == mainsPower &&
        other.solarPower == solarPower &&
        other.battery == battery &&
        other.signal == signal &&
        other.systemStatus == systemStatus &&
        other.silenceStatus == silenceStatus &&
        other.hooterStatus == hooterStatus &&
        other.hooterStatusReportedAt == hooterStatusReportedAt &&
        other.fireSystem == fireSystem &&
        other.wiredZone == wiredZone &&
        other.rfZone == rfZone &&
        other.wiredStatus == wiredStatus &&
        other.rfStatus == rfStatus &&
        other.wiredAlarm == wiredAlarm &&
        other.rfAlarm == rfAlarm &&
        other.extAlarm == extAlarm &&
        other.receivedAt == receivedAt;
  }

  @override
  int get hashCode => Object.hash(
        userId,
        phoneNo,
        mainsPower,
        solarPower,
        battery,
        signal,
        systemStatus,
        silenceStatus,
        hooterStatus,
        hooterStatusReportedAt,
        fireSystem,
        wiredZone,
        rfZone,
        wiredStatus,
        rfStatus,
        wiredAlarm,
        rfAlarm,
        extAlarm,
        receivedAt,
      );

  @override
  String toString() => 'DeviceStatus(phone=$phoneNo, system=$systemStatus, '
      'fireSystem=$fireSystem, wiredZone=$wiredZone, rfZone=$rfZone)';
}
