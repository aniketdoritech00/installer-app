part of 'controls_cubit.dart';

class ControlState {
  final bool isLoading;
  final bool isArmed;
  final bool isHooterOn;
  final bool isArmingDisarming;
  final bool armingDisarmingFailed;
  final bool isSilentLoading;
  final bool silentFailed;
  final String? lastUpdatedPhone;
  /// Button/UI state
  final String status;
  final Color statusColor;
  final int buttonIndex;

  final DeviceStatus? deviceStatus;
  final String? rawStatusMessage; //  ADD THIS
  /// Alarm event flag
  final bool hasNewAlarm;
  final String? alarmMessage;

  /// SMS delivery status
  final String deliveryStatus; // sent / delivered / no_response

  final String? errorMessage;

  ControlState( {
    this.isArmed = false,
    this.isHooterOn = false,
    this.isArmingDisarming = false,
    this.armingDisarmingFailed = false,
    this.isSilentLoading = false,
    this.silentFailed = false,
    this.deviceStatus,
    required this.isLoading,
    required this.status,
    required this.statusColor,
    required this.buttonIndex,
    required this.rawStatusMessage,
    required this.hasNewAlarm,
    required this.deliveryStatus,
    this.lastUpdatedPhone,
    this.alarmMessage,
    this.errorMessage,
  });

  factory ControlState.initial() => ControlState(
    isLoading: false,
    isArmingDisarming: false,
    armingDisarmingFailed: false,
    isSilentLoading: false,
    silentFailed: false,
    status: "UNKNOWN",
    statusColor: Colors.grey,
    buttonIndex: -1,
    rawStatusMessage: '',
    hasNewAlarm: false,
    deliveryStatus: "no_response",
    lastUpdatedPhone: null,
    alarmMessage: null,
    errorMessage: null,
  );

  ControlState copyWith({
    bool? isLoading,
    String? status,
    bool? isArmed,
    bool? isHooterOn,
    bool? isArmingDisarming,
    bool? armingDisarmingFailed,
    bool? isSilentLoading,
    bool? silentFailed,
    String? lastUpdatedPhone,
    Color? statusColor,
    int? buttonIndex,
    String? rawStatusMessage,
    bool? hasNewAlarm,
    String? deliveryStatus,
    String? alarmMessage,
    String? errorMessage,
    DeviceStatus? deviceStatus,
  }) {
    return ControlState(
      isLoading: isLoading ?? this.isLoading,
      status: status ?? this.status,
      isArmed: isArmed ?? this.isArmed,
      isHooterOn: isHooterOn ?? this.isHooterOn,
      isArmingDisarming: isArmingDisarming ?? this.isArmingDisarming,
      armingDisarmingFailed: armingDisarmingFailed ?? this.armingDisarmingFailed,
      isSilentLoading: isSilentLoading ?? this.isSilentLoading,
      silentFailed: silentFailed ?? this.silentFailed,
      lastUpdatedPhone: lastUpdatedPhone ?? this.lastUpdatedPhone,
      statusColor: statusColor ?? this.statusColor,
      buttonIndex: buttonIndex ?? this.buttonIndex,
      rawStatusMessage: rawStatusMessage ?? this.rawStatusMessage,
      hasNewAlarm: hasNewAlarm ?? this.hasNewAlarm,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      alarmMessage: alarmMessage,
      errorMessage: errorMessage,
      deviceStatus: deviceStatus ?? this.deviceStatus,
    );
  }
}



// part of 'controls_cubit.dart';
//
//
// class ControlState {
//   final bool isLoading;
//   final String status;
//   final Color statusColor;
//   final int buttonIndex;
//   final String? errorMessage;
//
//   ControlState({
//     required this.isLoading,
//     required this.status,
//     required this.statusColor,
//     required this.buttonIndex,
//     this.errorMessage,
//   });
//
//   factory ControlState.initial() => ControlState(
//     isLoading: false,
//     status: "UNKNOWN",
//     statusColor: Colors.grey,
//     buttonIndex: -1,
//     errorMessage: null,
//   );
//
//   ControlState copyWith({
//     bool? isLoading,
//     String? status,
//     Color? statusColor,
//     int? buttonIndex,
//     String? errorMessage,
//   }) {
//     return ControlState(
//       isLoading: isLoading ?? this.isLoading,
//       status: status ?? this.status,
//       statusColor: statusColor ?? this.statusColor,
//       buttonIndex: buttonIndex ?? this.buttonIndex,
//       errorMessage: errorMessage,
//     );
//   }
// }
//
// class StatusControlState {
//   final bool isLoading;
//   final String status;
//   final String? errorMessage;
//
//   StatusControlState({
//     required this.isLoading,
//     required this.status,
//     this.errorMessage,
//   });
//
//   factory StatusControlState.initial() => StatusControlState(
//     isLoading: false,
//     status: "UNKNOWN",
//     errorMessage: null,
//   );
//
//   StatusControlState copyWith({
//     bool? isLoading,
//     String? status,
//     String? errorMessage,
//   }) {
//     return StatusControlState(
//       isLoading: isLoading ?? this.isLoading,
//       status: status ?? this.status,
//       errorMessage: errorMessage,
//     );
//   }
// }
