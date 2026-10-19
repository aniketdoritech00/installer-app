import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/auth/repositories/auth_db_service.dart';

part 'passcode_state.dart';

class PasscodeCubit extends Cubit<PasscodeState> {
  static const int _passcodeLength = 4;
  static const int _maxAttempts = 5;

  PasscodeCubit() : super(PasscodeState.initial());

  Future<void> loadPasscode(String? initialPasscode) async {
    emit(state.copyWith(isLoading: true));

    try {
      await AppPreferences.reload();
      final passcode = await AuthDbService.getStoredPasscode();

      final effectivePasscode = initialPasscode ?? passcode;

      emit(
        state.copyWith(
          storedPasscode: effectivePasscode,
          isLoading: false,
          showError: false,
          errorMessage: '',
          remainingAttempts: _maxAttempts,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          showError: true,
          errorMessage: 'Unable to load passcode.',
        ),
      );
    }
  }

  void onNumberPressed(String number, {required VoidCallback onSuccess}) {
    if (state.isLoading || state.isLocked) return;

    if (!state.hasStoredPasscode) {
      _showError('Please register first.');
      return;
    }

    if (state.enteredPasscode.length >= _passcodeLength) return;

    HapticFeedback.lightImpact();

    final updatedPasscode = List<String>.from(state.enteredPasscode)..add(number);

    emit(
      state.copyWith(
        enteredPasscode: updatedPasscode,
        showError: false,
        errorMessage: '',
      ),
    );

    if (updatedPasscode.length == _passcodeLength) {
      _verifyPasscode(updatedPasscode.join(), onSuccess: onSuccess);
    }
  }

  void onDeletePressed() {
    if (state.isLoading || state.isLocked) return;
    if (state.enteredPasscode.isEmpty) return;

    HapticFeedback.lightImpact();

    final updatedPasscode = List<String>.from(state.enteredPasscode)..removeLast();

    emit(
      state.copyWith(
        enteredPasscode: updatedPasscode,
        showError: false,
        errorMessage: '',
      ),
    );
  }

  void _verifyPasscode(String enteredPasscode, {required VoidCallback onSuccess}) {
    final savedPasscode = state.storedPasscode;

    if (savedPasscode == null || savedPasscode.isEmpty) {
      _showError('Passcode is not configured.');
      return;
    }

    if (enteredPasscode == savedPasscode) {
      HapticFeedback.heavyImpact();
      emit(state.copyWith(isSuccess: true, showError: false, errorMessage: ''));
      onSuccess();
      return;
    }

    final newRemaining = state.remainingAttempts - 1;

    if (newRemaining <= 0) {
      HapticFeedback.heavyImpact();
      emit(
        state.copyWith(
          isLocked: true,
          showError: true,
          errorMessage: 'Too many incorrect attempts.',
          enteredPasscode: [],
          remainingAttempts: 0,
        ),
      );
      return;
    }

    HapticFeedback.heavyImpact();
    emit(
      state.copyWith(
        remainingAttempts: newRemaining,
        showError: true,
        errorMessage:
            'Incorrect passcode. $newRemaining attempt${newRemaining == 1 ? '' : 's'} remaining.',
        enteredPasscode: [],
      ),
    );
  }

  void toggleObscure() {
    emit(state.copyWith(obscurePasscode: !state.obscurePasscode));
  }

  void _showError(String message) {
    HapticFeedback.heavyImpact();
    emit(state.copyWith(showError: true, errorMessage: message));
  }

  void clearError() {
    emit(state.copyWith(showError: false, errorMessage: ''));
  }

  void resetSuccess() {
    emit(state.copyWith(isSuccess: false));
  }
}
