
enum SmsCategory {
  healthStatus,
  systemStatus,
  configurationChange,
  alarmEvent,
  panelUserData,
  unknown,
}

final List<String> configKeywords = [
  "PASSCODE CHANGED",
  "ZONE LABEL CHANGED",
  "ZONE PROPERTY CHANGED",
  "ZONE MESSAGE CHANGED",
  "RETRY TIME CHANGED",
  "DATE & TIME CHANGED",
  "SILENT MODE CHANGED",
  "DELAY TIME CHANGED",
  "ALARM TIME CHANGED",
  "SYSTEM RESET.",
  "RESET",
];

SmsCategory detectSmsCategory(String body) {
  final text = body.toUpperCase();

  if (text.contains('MAINS POWER')) {
    return SmsCategory.healthStatus;
  }

  /// Alarm Events
  if (text.contains("ALARM ->")) {
    return SmsCategory.alarmEvent;
  }

  /// System Status
  if (text.contains("SYSTEM ARMED") || text.contains("SYSTEM DISARMED")) {
    return SmsCategory.systemStatus;
  }

  /// Configuration Changes
  final matchedKeyword = configKeywords.firstWhere(
    (k) => text.contains(k),
    orElse: () => '',
  );

  if (matchedKeyword.isNotEmpty) {
    return SmsCategory.configurationChange;
  }

  return SmsCategory.unknown;
}

void main() {
  final messages = [
    "DIGITALS ALERT: RESET",
    "DIGITALS ALERT: Reset",
    "DIGITALS ALERT: ALARM -> Intruder",
    "DIGITALS ALERT: SYSTEM RESET.",
  ];

  for (var msg in messages) {
    final clean = msg.replaceAll("DIGITALS ALERT:", "").trim();
    final type = detectSmsCategory(clean);
    print("Message: '$msg' -> Category: $type");
  }
}
