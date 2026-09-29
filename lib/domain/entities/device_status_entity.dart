import 'package:equatable/equatable.dart';

class DeviceStatusEntity extends Equatable {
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

  const DeviceStatusEntity({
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

  bool get isMainsOk => mainsPower.toLowerCase().contains('ok') || mainsPower.toLowerCase().contains('on');
  bool get isArmed => systemStatus.toLowerCase().contains('arm');

  @override
  List<Object?> get props => [
    userId,
    phoneNo,
    mainsPower,
    solarPower,
    battery,
    signal,
    systemStatus,
    wiredStatus,
    rfStatus,
    wiredAlarm,
    rfAlarm,
    extAlarm,
    receivedAt,
  ];
}
