part of 'device_status_cubit.dart';

abstract class DeviceStatusState {}

class DeviceStatusInitial extends DeviceStatusState {}

class DeviceStatusLoading extends DeviceStatusState {}

class DeviceStatusLoaded extends DeviceStatusState {
  final List<DeviceStatus> list;
  final DeviceStatus? deviceStatus;

  DeviceStatusLoaded(this.list, {this.deviceStatus});
}

class DeviceStatusError extends DeviceStatusState {
  final String message;

  DeviceStatusError(this.message);
}
