part of 'device_settings_cubit.dart';

abstract class DeviceSettingsState {}

class DeviceSettingsInitial extends DeviceSettingsState {}

class DeviceSettingsLoading extends DeviceSettingsState {}

class DeviceSettingsLoaded extends DeviceSettingsState {
  final List<SiteMasterModel> sites;
  DeviceSettingsLoaded(this.sites);
}

class DeviceSettingsError extends DeviceSettingsState {
  final String message;
  DeviceSettingsError(this.message);
}
