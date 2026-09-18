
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

  /// System Status
  if (text.contains("SYSTEM ARMED") || text.contains("SYSTEM DISARMED")) {
    return SmsCategory.systemStatus;
  }

  /// Configuration Changes - Check this BEFORE Alarm Events
  final matchedKeyword = configKeywords.firstWhere(
    (k) => text.contains(k),
    orElse: () => '',
  );

  if (matchedKeyword.isNotEmpty) {
    return SmsCategory.configurationChange;
  }

  /// Alarm Events
  if (text.contains("ALARM ->") || text.contains("RESET")) {
    return SmsCategory.alarmEvent;
  }

  return SmsCategory.unknown;
}

void main() {
  final testCases = [
    "Protection mode changed.",
    "Protection mode changed. RESET",
    "RESET",
    "ALARM -> ZONE 01",
    "ALARM RESET", // Should be configurationChange now because it contains RESET and we check config first
    "SYSTEM RESET.", // Should be configurationChange
  ];

  for (var body in testCases) {
    print("Body: '$body' => Category: ${detectSmsCategory(body)}");
  }
}
