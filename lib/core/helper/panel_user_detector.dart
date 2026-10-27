bool isPanelUserDataMessage(String message) {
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

  // If it explicitly references USER or has USP with commas
  if (upper.contains("USER") || (upper.contains("USP") && upper.contains(','))) {
    return true;
  }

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
