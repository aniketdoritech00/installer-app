part of 'permission_cubit.dart';

enum PermissionStep {
  sms,
  phone,
  notification,
  storage,
  battery,
  fullScreenIntent,
  completed,
}

enum PermissionFlowStatus {
  initial,
  checking,
  requesting,
  rationale,
  permanentlyDenied,
  restrictedSettings,
  waitingForSettings,
  allGranted,
  error,
}

class PermissionState extends Equatable {
  final PermissionStep step;
  final PermissionFlowStatus status;
  final Permission? currentPermission;
  final String? errorMessage;

  const PermissionState({
    required this.step,
    required this.status,
    this.currentPermission,
    this.errorMessage,
  });

  factory PermissionState.initial() {
    return const PermissionState(
      step: PermissionStep.sms,
      status: PermissionFlowStatus.initial,
    );
  }

  PermissionState copyWith({
    PermissionStep? step,
    PermissionFlowStatus? status,
    Permission? currentPermission,
    String? errorMessage,
    bool clearPermission = false,
    bool clearError = false,
  }) {
    return PermissionState(
      step: step ?? this.step,
      status: status ?? this.status,
      currentPermission: clearPermission
          ? null
          : currentPermission ?? this.currentPermission,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [step, status, currentPermission, errorMessage];
}
