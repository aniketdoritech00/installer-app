part of 'health_details_cubit.dart';

class HealthDetailsState extends Equatable {
  final DeviceStatus? device;
  final int? siteId;
  final bool? isFireGuard;
  final bool isHealthLoading;
  final int remainingHealthSeconds;
  final bool isZoneLoading;
  final int remainingZoneSeconds;
  final String? actionSuccess;
  final String? actionError;

  const HealthDetailsState({
    this.device,
    this.siteId,
    this.isFireGuard,
    this.isHealthLoading = false,
    this.remainingHealthSeconds = 0,
    this.isZoneLoading = false,
    this.remainingZoneSeconds = 0,
    this.actionSuccess,
    this.actionError,
  });

  HealthDetailsState copyWith({
    DeviceStatus? device,
    int? siteId,
    bool? isFireGuard,
    bool? isHealthLoading,
    int? remainingHealthSeconds,
    bool? isZoneLoading,
    int? remainingZoneSeconds,
    String? actionSuccess,
    String? actionError,
    bool clearSuccess = false,
    bool clearError = false,
  }) {
    return HealthDetailsState(
      device: device ?? this.device,
      siteId: siteId ?? this.siteId,
      isFireGuard: isFireGuard ?? this.isFireGuard,
      isHealthLoading: isHealthLoading ?? this.isHealthLoading,
      remainingHealthSeconds:
          remainingHealthSeconds ?? this.remainingHealthSeconds,
      isZoneLoading: isZoneLoading ?? this.isZoneLoading,
      remainingZoneSeconds:
          remainingZoneSeconds ?? this.remainingZoneSeconds,
      actionSuccess:
          clearSuccess ? null : (actionSuccess ?? this.actionSuccess),
      actionError: clearError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        device,
        siteId,
        isFireGuard,
        isHealthLoading,
        remainingHealthSeconds,
        isZoneLoading,
        remainingZoneSeconds,
        actionSuccess,
        actionError,
      ];
}
