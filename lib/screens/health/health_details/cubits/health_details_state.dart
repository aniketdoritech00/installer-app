part of 'health_details_cubit.dart';

abstract class HealthDetailsState {}

class HealthDetailsInitial extends HealthDetailsState {}

class HealthDetailsLoading extends HealthDetailsState {}

class HealthDetailsLoaded extends HealthDetailsState {
  final DeviceStatus device;
  HealthDetailsLoaded(this.device);
}

class HealthDetailsError extends HealthDetailsState {
  final String message;
  HealthDetailsError(this.message);
}
