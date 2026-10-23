bool isPanelUserDataMessage(String message) {
  final upper = message.toUpperCase().trim();

  // If it explicitly references USP or USER
  if (upper.contains("USP") || upper.contains("USER")) return true;

  // Clean headers if present
  String trimmed = upper;
  if (trimmed.startsWith("DIGITALS ALERT:")) {
    trimmed = trimmed.substring("DIGITALS ALERT:".length).trim();
  } else if (trimmed.startsWith("DIGITALS ALERT")) {
    trimmed = trimmed.substring("DIGITALS ALERT".length).trim();
  }

  if (trimmed.contains(',')) {
    return true;
  }

  return false;
}
