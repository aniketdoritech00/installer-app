String cleanPhoneNumber(String raw) {
  // Remove all non-digit characters
  final digits = raw.replaceAll(RegExp(r'\D'), '');

  // If it starts with country code 91 and has 12 digits, remove the first 2
  if (digits.length == 12 && digits.startsWith('91')) {
    return digits.substring(2);
  }

  // If it's already 10 digits, return as is
  if (digits.length == 10) return digits;

  // Otherwise, return digits anyway
  return digits;
}