import 'package:di_cqur/core/helper/biometric_helper.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:local_auth/local_auth.dart';

part 'biometric_auth_state.dart';

class BiometricAuthCubit extends Cubit<BiometricAuthState> {
  final LocalAuthentication _localAuth;

  BiometricAuthCubit({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication(),
        super(const BiometricAuthState());

  Future<void> checkBiometrics() async {
    emit(state.copyWith(status: BiometricAuthStatus.checking));

    try {
      final biometricStatus = await checkBiometricStatus();

      if (biometricStatus == BiometricStatus.available &&
          biometricStatus != BiometricStatus.notEnrolled) {
        final biometrics = await _localAuth.getAvailableBiometrics();
        if (!isClosed) {
          emit(
            state.copyWith(
              status: BiometricAuthStatus.available,
              availableBiometrics: biometrics,
            ),
          );
          if (biometrics.isNotEmpty) {
            authenticate();
          }
        }
      } else {
        if (!isClosed) {
          emit(
            state.copyWith(
              status: BiometricAuthStatus.initial,
              availableBiometrics: [],
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error checking biometrics: $e');
      if (!isClosed) {
        emit(
          state.copyWith(
            status: BiometricAuthStatus.initial,
            availableBiometrics: [],
          ),
        );
      }
    }
  }

  Future<void> authenticate() async {
    if (state.isAuthenticating) return;

    emit(
      state.copyWith(
        status: BiometricAuthStatus.authenticating,
        clearError: true,
      ),
    );

    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authentication required for access.',
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );

      if (!isClosed) {
        if (authenticated) {
          emit(state.copyWith(status: BiometricAuthStatus.success));
        } else {
          emit(state.copyWith(status: BiometricAuthStatus.canceled));
        }
      }
    } catch (e) {
      final String code = (e is PlatformException) ? e.code : e.toString();
      final String codeLower = code.toLowerCase();

      if (codeLower.contains('usercanceled') ||
          codeLower.contains('canceled') ||
          codeLower.contains('cancel') ||
          codeLower.contains('auth_canceled')) {
        debugPrint("🔒 Biometric authentication canceled by user");
        if (!isClosed) {
          emit(state.copyWith(status: BiometricAuthStatus.canceled));
        }
      } else {
        debugPrint("🔒 Biometric authentication error: $e");
        if (!isClosed) {
          emit(
            state.copyWith(
              status: BiometricAuthStatus.failure,
              errorMessage: _getErrorMessage(code),
            ),
          );
        }
      }
    }
  }

  void resetState() {
    emit(
      state.copyWith(
        status: BiometricAuthStatus.initial,
        clearError: true,
      ),
    );
  }

  String _getErrorMessage(String code) {
    switch (code) {
      case 'PasscodeNotSet':
        return 'Please set up a passcode on your device';
      case 'NotEnrolled':
        return 'No biometrics enrolled on this device';
      case 'NotAvailable':
        return 'Biometrics not available';
      case 'LockedOut':
        return 'Too many failed attempts. Try again later';
      case 'PermanentlyLockedOut':
        return 'Biometrics permanently locked. Use passcode';
      default:
        return 'Authentication failed. Please try again';
    }
  }
}
