part of 'health_dashboard_cubit.dart';

abstract class HealthDashboardState {}

class HealthDashboardInitial extends HealthDashboardState {}

class HealthDashboardLoading extends HealthDashboardState {}

class HealthDashboardLoaded extends HealthDashboardState {
  final List<DeviceStatus> list;
  final String? lastUpdatedPhone;

  HealthDashboardLoaded(this.list, {this.lastUpdatedPhone});
}

class HealthDashboardError extends HealthDashboardState {
  final String message;
  HealthDashboardError(this.message);
}
