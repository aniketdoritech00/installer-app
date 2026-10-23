class AuthSettings {
  final bool biometricEnabled;
  final String? passcode;

  AuthSettings({
    required this.biometricEnabled,
    this.passcode,
  });

  factory AuthSettings.fromMap(Map<String, dynamic> map) {
    return AuthSettings(
      biometricEnabled: map['biometric_enabled'] == 1,
      passcode: map['passcode'],
    );
  }
}
