part of 'device_status_cubit.dart';

abstract class DeviceStatusState {}

class DeviceStatusInitial extends DeviceStatusState {}

class DeviceStatusLoading extends DeviceStatusState {}

class DeviceStatusLoaded extends DeviceStatusState {
  final List<DeviceStatus> list;
  DeviceStatusLoaded(this.list);
}

class DeviceStatusError extends DeviceStatusState {
  final String message;
  DeviceStatusError(this.message);
}
