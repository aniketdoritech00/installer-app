part of 'passcode_cubit.dart';

class PasscodeState {
  final List<String> enteredPasscode;
  final String? storedPasscode;
  final String errorMessage;
  final bool showError;
  final int remainingAttempts;
  final bool isLoading;
  final bool obscurePasscode;
  final bool isLocked;
  final bool isSuccess;

  const PasscodeState({
    required this.enteredPasscode,
    this.storedPasscode,
    this.errorMessage = '',
    this.showError = false,
    this.remainingAttempts = 5,
    this.isLoading = true,
    this.obscurePasscode = true,
    this.isLocked = false,
    this.isSuccess = false,
  });

  factory PasscodeState.initial() => const PasscodeState(
        enteredPasscode: [],
      );

  bool get hasStoredPasscode => storedPasscode?.isNotEmpty == true;

  PasscodeState copyWith({
    List<String>? enteredPasscode,
    String? storedPasscode,
    String? errorMessage,
    bool? showError,
    int? remainingAttempts,
    bool? isLoading,
    bool? obscurePasscode,
    bool? isLocked,
    bool? isSuccess,
  }) {
    return PasscodeState(
      enteredPasscode: enteredPasscode ?? this.enteredPasscode,
      storedPasscode: storedPasscode ?? this.storedPasscode,
      errorMessage: errorMessage ?? this.errorMessage,
      showError: showError ?? this.showError,
      remainingAttempts: remainingAttempts ?? this.remainingAttempts,
      isLoading: isLoading ?? this.isLoading,
      obscurePasscode: obscurePasscode ?? this.obscurePasscode,
      isLocked: isLocked ?? this.isLocked,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}
