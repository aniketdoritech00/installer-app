part of 'permission_cubit.dart';

enum PermissionStep {
  sms,
  phone,
  restrictedSettings,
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
  final Map<PermissionStep, PermissionStatus> permissionStatuses;
  final String? errorMessage;
  final bool isSideLoaded;
  final bool isRestricted;
  final String? installerSource;

  const PermissionState({
    required this.step,
    required this.status,
    this.currentPermission,
    this.permissionStatuses = const {},
    this.errorMessage,
    this.isSideLoaded = false,
    this.isRestricted = false,
    this.installerSource,
  });

  factory PermissionState.initial() {
    return const PermissionState(
      step: PermissionStep.sms,
      status: PermissionFlowStatus.initial,
      permissionStatuses: {},
      isSideLoaded: false,
      isRestricted: false,
    );
  }

  bool get isAllGranted =>
      permissionStatuses.values.every((status) => status.isGranted);

  PermissionState copyWith({
    PermissionStep? step,
    PermissionFlowStatus? status,
    Permission? currentPermission,
    Map<PermissionStep, PermissionStatus>? permissionStatuses,
    String? errorMessage,
    bool? isSideLoaded,
    bool? isRestricted,
    String? installerSource,
    bool clearPermission = false,
    bool clearError = false,
  }) {
    return PermissionState(
      step: step ?? this.step,
      status: status ?? this.status,
      currentPermission: clearPermission
          ? null
          : currentPermission ?? this.currentPermission,
      permissionStatuses: permissionStatuses ?? this.permissionStatuses,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isSideLoaded: isSideLoaded ?? this.isSideLoaded,
      isRestricted: isRestricted ?? this.isRestricted,
      installerSource: installerSource ?? this.installerSource,
    );
  }

  @override
  List<Object?> get props => [
    step,
    status,
    currentPermission,
    permissionStatuses,
    errorMessage,
    isSideLoaded,
    isRestricted,
    installerSource,
  ];
}
