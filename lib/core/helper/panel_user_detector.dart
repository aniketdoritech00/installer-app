import 'package:di_cqur/core/utils/panel_user_data_reader.dart';

bool hasDigitalsAlertHeader(String message) {
  final lines = message
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty);
  if (lines.isEmpty) return false;
  return RegExp(
    r'^DIGITALS\s+ALERT:?(?:\s|$)',
    caseSensitive: false,
  ).hasMatch(lines.first);
}

bool isPanelUserDataMessage(String message) {
  if (!hasDigitalsAlertHeader(message)) return false;

  final upper = message.toUpperCase().trim();

  // If it is configuration change / zone labels, it is NOT panel user data
  if (upper.contains("WIRED:") ||
      upper.contains("RF:") ||
      upper.contains("LABEL:") ||
      upper.contains("ZONE LABEL:") ||
      upper.contains("RF ZONE LABEL:") ||
      upper.contains("USP CHANGED") ||
      upper.contains("USP UPDATED") ||
      upper.contains("USP SET")) {
    return false;
  }

  return parseUSPData(message).users.isNotEmpty;
}
