part of 'devices_dashboard_cubit.dart';

abstract class DevicesDashboardState extends Equatable {
  const DevicesDashboardState();

  @override
  List<Object?> get props => [];
}

class DevicesDashboardInitial extends DevicesDashboardState {
  const DevicesDashboardInitial();
}

class DevicesDashboardLoading extends DevicesDashboardState {
  const DevicesDashboardLoading();
}

class DevicesDashboardLoaded extends DevicesDashboardState {
  final List<SiteMasterModel> sites;
  final bool isBiometricEnabled;

  const DevicesDashboardLoaded(
    this.sites, {
    this.isBiometricEnabled = false,
  });

  List<SiteMasterModel> get enabledSites =>
      sites.where((site) => site.isEnable == 1).toList();

  int get totalCount => sites.length;
  int get activeCount => enabledSites.length;

  DevicesDashboardLoaded copyWith({
    List<SiteMasterModel>? sites,
    bool? isBiometricEnabled,
  }) {
    return DevicesDashboardLoaded(
      sites ?? this.sites,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
    );
  }

  @override
  List<Object?> get props => [sites, isBiometricEnabled];
}

class DevicesDashboardError extends DevicesDashboardState {
  final String message;
  const DevicesDashboardError(this.message);

  @override
  List<Object?> get props => [message];
}
