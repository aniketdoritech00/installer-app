import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

final LocalAuthentication _localAuth = LocalAuthentication();

Future<bool> checkBiometricAvailable() async {
  try {
    final canAuthenticate =
        await _localAuth.canCheckBiometrics ||
            await _localAuth.isDeviceSupported();

    if (!canAuthenticate) return false;

    final biometrics = await _localAuth.getAvailableBiometrics();

    return biometrics.isNotEmpty;
  } catch (e) {
    debugPrint('Biometric check failed: $e');
    return false;
  }
}


enum BiometricStatus {
  available,
  noHardware,
  notEnrolled,
}

Future<BiometricStatus> checkBiometricStatus() async {
  try {
    final isSupported = await _localAuth.isDeviceSupported();

    if (!isSupported) {
      return BiometricStatus.noHardware;
    }

    final biometrics = await _localAuth.getAvailableBiometrics();

    if (biometrics.isEmpty) {
      return BiometricStatus.notEnrolled;
    }

    return BiometricStatus.available;
  } catch (e) {
    debugPrint('Biometric check failed: $e');
    return BiometricStatus.noHardware;
  }
}