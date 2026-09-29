part of 'change_passcode_cubit.dart';

enum ChangePasscodeStatus {
  initial,
  verifying,
  sending,
  syncing,
  success,
  failure,
}

enum PasscodeFieldType { current, newPin, confirm }

class ChangePasscodeState extends Equatable {
  static const int pinLength = 4;

  final ChangePasscodeStatus status;
  final String currentPin;
  final String newPin;
  final String confirmPin;
  final bool showCurrent;
  final bool showNew;
  final bool showConfirm;
  final String? errorMessage;
  final String? successMessage;
  final String? pendingNewPasscode;

  const ChangePasscodeState({
    this.status = ChangePasscodeStatus.initial,
    this.currentPin = '',
    this.newPin = '',
    this.confirmPin = '',
    this.showCurrent = false,
    this.showNew = false,
    this.showConfirm = false,
    this.errorMessage,
    this.successMessage,
    this.pendingNewPasscode,
  });

  factory ChangePasscodeState.initial() => const ChangePasscodeState();

  bool get isSaving =>
      status == ChangePasscodeStatus.verifying ||
      status == ChangePasscodeStatus.sending ||
      status == ChangePasscodeStatus.syncing;

  bool get isSyncing => status == ChangePasscodeStatus.syncing;

  bool get isSuccess => status == ChangePasscodeStatus.success;

  bool get isFailure => status == ChangePasscodeStatus.failure;

  bool get pinsMatch =>
      newPin.length == pinLength &&
      confirmPin.length == pinLength &&
      newPin == confirmPin;

  String? validate() {
    if (currentPin.trim().isEmpty || currentPin.trim().length != pinLength) {
      return 'Please enter your current 4-digit passcode';
    }
    if (newPin.trim().isEmpty || newPin.trim().length != pinLength) {
      return 'Please enter a new 4-digit passcode';
    }
    if (confirmPin.trim().isEmpty || confirmPin.trim().length != pinLength) {
      return 'Please confirm your new 4-digit passcode';
    }
    if (currentPin.trim() == newPin.trim()) {
      return 'New passcode must be different from current passcode';
    }
    if (newPin.trim() != confirmPin.trim()) {
      return 'New passcode and confirm passcode do not match';
    }
    return null;
  }

  ChangePasscodeState copyWith({
    ChangePasscodeStatus? status,
    String? currentPin,
    String? newPin,
    String? confirmPin,
    bool? showCurrent,
    bool? showNew,
    bool? showConfirm,
    String? errorMessage,
    String? successMessage,
    String? pendingNewPasscode,
    bool clearError = false,
  }) {
    return ChangePasscodeState(
      status: status ?? this.status,
      currentPin: currentPin ?? this.currentPin,
      newPin: newPin ?? this.newPin,
      confirmPin: confirmPin ?? this.confirmPin,
      showCurrent: showCurrent ?? this.showCurrent,
      showNew: showNew ?? this.showNew,
      showConfirm: showConfirm ?? this.showConfirm,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: successMessage ?? this.successMessage,
      pendingNewPasscode: pendingNewPasscode ?? this.pendingNewPasscode,
    );
  }

  @override
  List<Object?> get props => [
    status,
    currentPin,
    newPin,
    confirmPin,
    showCurrent,
    showNew,
    showConfirm,
    errorMessage,
    successMessage,
    pendingNewPasscode,
  ];
}
