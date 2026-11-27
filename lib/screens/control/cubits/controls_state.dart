part of 'controls_cubit.dart';

/// Immutable state for [ControlCubit].
///
/// Implements value-equality via [operator ==] and [hashCode] so that
/// [BlocBuilder] / [BlocConsumer] only rebuild when state actually changes.
class ControlState {
  // ─── Loading flags ───────────────────────────────────────────────────────────
  final bool isLoading;
  final bool isArmingDisarming;
  final bool armingDisarmingFailed;
  final bool isSilentLoading;
  final bool silentFailed;

  // ─── Device state ────────────────────────────────────────────────────────────
  final bool isArmed;
  final bool isHooterOn;
  final DeviceStatus? deviceStatus;

  // ─── UI state ────────────────────────────────────────────────────────────────
  final String status;
  final Color statusColor;
  final int buttonIndex;
  final String? lastUpdatedPhone;
  final String? rawStatusMessage;

  // ─── Alarm ───────────────────────────────────────────────────────────────────
  final bool hasNewAlarm;
  final String? alarmMessage;

  // ─── SMS delivery ────────────────────────────────────────────────────────────
  final String deliveryStatus;

  // ─── Error ───────────────────────────────────────────────────────────────────
  final String? errorMessage;

  // ─── Time Mismatch ──────────────────────────────────────────────────────────
  final AlarmTimeMismatchEvent? timeMismatchEvent;

  const ControlState({
    required this.isLoading,
    required this.status,
    required this.statusColor,
    required this.buttonIndex,
    required this.rawStatusMessage,
    required this.hasNewAlarm,
    required this.deliveryStatus,
    this.isArmed = false,
    this.isHooterOn = false,
    this.isArmingDisarming = false,
    this.armingDisarmingFailed = false,
    this.isSilentLoading = false,
    this.silentFailed = false,
    this.deviceStatus,
    this.lastUpdatedPhone,
    this.alarmMessage,
    this.errorMessage,
    this.timeMismatchEvent,
  });

  factory ControlState.initial() => const ControlState(
        isLoading: false,
        isArmingDisarming: false,
        armingDisarmingFailed: false,
        isSilentLoading: false,
        silentFailed: false,
        status: 'UNKNOWN',
        statusColor: Colors.grey,
        buttonIndex: -1,
        rawStatusMessage: '',
        hasNewAlarm: false,
        deliveryStatus: 'no_response',
        lastUpdatedPhone: null,
        alarmMessage: null,
        errorMessage: null,
        timeMismatchEvent: null,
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
    AlarmTimeMismatchEvent? timeMismatchEvent,
    bool clearTimeMismatch = false,
  }) {
    return ControlState(
      isLoading: isLoading ?? this.isLoading,
      status: status ?? this.status,
      isArmed: isArmed ?? this.isArmed,
      isHooterOn: isHooterOn ?? this.isHooterOn,
      isArmingDisarming: isArmingDisarming ?? this.isArmingDisarming,
      armingDisarmingFailed:
          armingDisarmingFailed ?? this.armingDisarmingFailed,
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
      timeMismatchEvent: clearTimeMismatch
          ? null
          : (timeMismatchEvent ?? this.timeMismatchEvent),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ControlState &&
        other.isLoading == isLoading &&
        other.isArmed == isArmed &&
        other.isHooterOn == isHooterOn &&
        other.isArmingDisarming == isArmingDisarming &&
        other.armingDisarmingFailed == armingDisarmingFailed &&
        other.isSilentLoading == isSilentLoading &&
        other.silentFailed == silentFailed &&
        other.lastUpdatedPhone == lastUpdatedPhone &&
        other.status == status &&
        other.statusColor == statusColor &&
        other.buttonIndex == buttonIndex &&
        other.rawStatusMessage == rawStatusMessage &&
        other.hasNewAlarm == hasNewAlarm &&
        other.deliveryStatus == deliveryStatus &&
        other.alarmMessage == alarmMessage &&
        other.errorMessage == errorMessage &&
        other.deviceStatus == deviceStatus &&
        other.timeMismatchEvent == timeMismatchEvent;
  }

  @override
  int get hashCode => Object.hash(
        isLoading,
        isArmed,
        isHooterOn,
        isArmingDisarming,
        armingDisarmingFailed,
        isSilentLoading,
        silentFailed,
        lastUpdatedPhone,
        status,
        statusColor,
        buttonIndex,
        rawStatusMessage,
        hasNewAlarm,
        deliveryStatus,
        alarmMessage,
        errorMessage,
        deviceStatus,
        timeMismatchEvent,
      );
}
