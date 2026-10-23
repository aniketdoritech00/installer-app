part of 'biometric_auth_cubit.dart';

enum BiometricAuthStatus {
  initial,
  checking,
  available,
  authenticating,
  success,
  canceled,
  failure,
}

class BiometricAuthState extends Equatable {
  final BiometricAuthStatus status;
  final List<BiometricType> availableBiometrics;
  final String? errorMessage;

  const BiometricAuthState({
    this.status = BiometricAuthStatus.initial,
    this.availableBiometrics = const [],
    this.errorMessage,
  });

  bool get isAuthenticating => status == BiometricAuthStatus.authenticating;

  bool get isSuccess => status == BiometricAuthStatus.success;

  bool get isFailure => status == BiometricAuthStatus.failure;

  bool get isAvailable => availableBiometrics.isNotEmpty;

  BiometricType? get primaryType {
    if (availableBiometrics.contains(BiometricType.face)) {
      return BiometricType.face;
    }
    if (availableBiometrics.contains(BiometricType.iris)) {
      return BiometricType.iris;
    }
    if (availableBiometrics.contains(BiometricType.fingerprint) ||
        availableBiometrics.contains(BiometricType.strong) ||
        availableBiometrics.contains(BiometricType.weak)) {
      return BiometricType.fingerprint;
    }
    return availableBiometrics.isNotEmpty ? availableBiometrics.first : null;
  }

  IconData get biometricIcon {
    final type = primaryType;
    if (type == BiometricType.face) return Icons.face_retouching_natural;
    if (type == BiometricType.iris) return Icons.remove_red_eye_rounded;
    return Icons.fingerprint_rounded;
  }

  String get biometricLabel {
    final type = primaryType;
    if (type == BiometricType.face) return 'Face ID';
    if (type == BiometricType.iris) return 'Iris Scan';
    return 'Fingerprint';
  }

  BiometricAuthState copyWith({
    BiometricAuthStatus? status,
    List<BiometricType>? availableBiometrics,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BiometricAuthState(
      status: status ?? this.status,
      availableBiometrics: availableBiometrics ?? this.availableBiometrics,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, availableBiometrics, errorMessage];
}
