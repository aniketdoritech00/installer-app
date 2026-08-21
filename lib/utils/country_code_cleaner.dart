String cleanPhoneNumber(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return '';
  }

  final digits = raw.replaceAll(RegExp(r'\D'), '');

  if (digits.length > 10 && digits.startsWith('91')) {
    return digits.substring(digits.length - 10);
  }

  if (digits.length >= 10) {
    return digits.substring(digits.length - 10);
  }

  return digits;
}
