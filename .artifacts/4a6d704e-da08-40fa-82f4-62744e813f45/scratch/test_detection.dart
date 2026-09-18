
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
  "LABEL:",
  "ZONE PROPERTY CHANGED",
  "ZONE MESSAGE CHANGED",
  "RETRY TIME CHANGED",
  "DATE & TIME CHANGED",
  "SILENT MODE CHANGED",
  "DELAY TIME CHANGED",
  "ALARM TIME CHANGED",
  "PROTECTION MODE",
  "SYSTEM RESET.",
  "RESET",
];

SmsCategory detectSmsCategory(String body) {
  final text = body.toUpperCase();

  if (text.contains('MAINS POWER')) {
    return SmsCategory.healthStatus;
  }

  /// Alarm Events
  if (text.contains("ALARM ->") || text.contains("RESET")) {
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
  final testCases = [
    "Protection mode changed.",
    "PROTECTION MODE CHANGED.",
    "DIGITALS ALERT: Protection mode changed.",
    "Protection mode changed. RESET",
    "SYSTEM RESET.",
    "ALARM -> ZONE 01",
  ];

  for (var body in testCases) {
    print("Body: '$body' => Category: ${detectSmsCategory(body)}");
  }
}
