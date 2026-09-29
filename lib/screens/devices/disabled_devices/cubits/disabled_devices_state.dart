part of 'disabled_devices_cubit.dart';

abstract class DisabledDevicesState {}

class DisabledDevicesInitial extends DisabledDevicesState {}

class DisabledDevicesLoading extends DisabledDevicesState {}

class DisabledDevicesLoaded extends DisabledDevicesState {
  final List<SiteMasterModel> disabledSites;
  DisabledDevicesLoaded(this.disabledSites);
}

class DisabledDevicesError extends DisabledDevicesState {
  final String message;
  DisabledDevicesError(this.message);
}
