import 'package:flutter/foundation.dart';

import 'package:di_cqur/core/helper/panel_user_detecter.dart';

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
  "WIRED:",
  "RF:",
  "RF ZONE LABEL:",
  "ZONE PROPERTY CHANGED",
  "ZONE MESSAGE CHANGED",
  "RETRY TIME CHANGED",
  "DATE & TIME CHANGED",
  "SILENT MODE CHANGED",
  "DELAY TIME CHANGED",
  "ALARM TIME CHANGED",
  "PROTECTION MODE",
];

SmsCategory detectSmsCategory(String body) {
  final text = body.toUpperCase();

  debugPrint("=== detectSmsCategory ===");
  debugPrint("Original Body: $body");
  debugPrint("Uppercase Text: $text");
  debugPrint("Uppercase Text: >$text<");
  if (text.contains('MAINS') ||
      text.contains('BATTERY') ||
      text.contains('SIGNAL') ||
      text.contains('VOLT') ||
      text.contains('HEALTH')) {
    debugPrint("Matched: healthStatus");
    return SmsCategory.healthStatus;
  }

  if (isPanelUserDataMessage(text)) {
    debugPrint("Matched: panelUserData");
    return SmsCategory.panelUserData;
  }

  /// System Status - Check for ARMED/DISARMED but ensure it's not part of an Alarm message
  if ((text.contains("ARMED") || text.contains("DISARMED")) &&
      !text.contains("ALARM") &&
      !text.contains("RESET")) {
    debugPrint("Matched: systemStatus");
    return SmsCategory.systemStatus;
  }

  /// Configuration Changes
  final matchedKeyword = configKeywords.firstWhere(
    (k) => text.contains(k),
    orElse: () => '',
  );

  if (matchedKeyword.isNotEmpty) {
    debugPrint("Matched: configurationChange (keyword: $matchedKeyword)");
    return SmsCategory.configurationChange;
  }

  /// Alarm Events - Only messages containing '->' (e.g. Abhishek:Alarm ->Sensor Alarm) or RESET
  if (text.contains("->") || text.contains("RESET")) {
    debugPrint("Matched: alarmEvent");
    return SmsCategory.alarmEvent;
  }

  for (var keyword in configKeywords) {
    debugPrint("Checking keyword: >$keyword<");
    debugPrint("Contains? ${text.contains(keyword)}");
  }

  debugPrint("Matched: unknown");
  return SmsCategory.unknown;
}

// SmsCategory detectSmsCategory(String body) {
//   final text = body.toUpperCase();
//   if (text.contains('MAINS POWER')) {
//     return SmsCategory.healthStatus;
//   }
//
//   /// Alarm Events
//   if (text.contains("ALARM ->")) {
//     return SmsCategory.alarmEvent;
//   }
//   // if (text.toUpperCase().contains("USP")) {
//   //   return SmsCategory.panelUserData;
//   // }
//   if (isPanelUserDataMessage(text)) {
//     return SmsCategory.panelUserData;
//   }
//
//   /// System Status
//   if (text.contains("SYSTEM ARMED") ||
//       text.contains("SYSTEM DISARMED") //||
//   //text.contains("SYSTEM RESET")
//   ) {
//     return SmsCategory.systemStatus;
//   }
//
//   /// Configuration Changes
//   if (configKeywords.any((k) => text.toUpperCase().contains(k))) {
//     return SmsCategory.configurationChange;
//   }
//   return SmsCategory.unknown;
// }
