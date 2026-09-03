
enum ConfigChangeType {
  reset,
  passcodeChanged,
  protectionModeChanged,
  unknown,
}

const Map<ConfigChangeType, String> configKeywords = {
  ConfigChangeType.passcodeChanged: "PASSCODE CHANGED",
  ConfigChangeType.protectionModeChanged: "PROTECTION MODE",
  ConfigChangeType.reset: "RESET",
};

ConfigChangeType detectConfiguration(String body) {
  final text = body.toUpperCase();
  for (final entry in configKeywords.entries) {
    if (text.contains(entry.value)) {
      return entry.key;
    }
  }
  return ConfigChangeType.unknown;
}

void main() {
  final testCases = [
    "Protection mode changed.",
    "Protection mode changed. RESET",
    "RESET",
    "PASSCODE CHANGED. RESET",
  ];

  for (var body in testCases) {
    print("Body: '$body' => Detected: ${detectConfiguration(body)}");
  }
}
