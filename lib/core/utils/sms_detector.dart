import 'package:di_cqur/core/helper/panel_user_detector.dart';
import 'package:di_cqur/core/utils/zone_fault.dart';
import 'package:flutter/foundation.dart';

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
  "DIAL COUNT",
  "RETRY COUNT",
  "USP CHANGED",
];

SmsCategory detectSmsCategory(String body) {
  final text = body.toUpperCase();

  debugPrint("=== detectSmsCategory ===");
  debugPrint("Original Body: $body");
  debugPrint("Uppercase Text: $text");

  if (ZoneFault.parseAll(body).isNotEmpty || isFormattedAlarmMessage(body)) {
    debugPrint("Matched: alarmEvent");
    return SmsCategory.alarmEvent;
  }

  if (isPanelUserDataMessage(text)) {
    debugPrint("Matched: panelUserData");
    return SmsCategory.panelUserData;
  }

  final panelArmStatus = RegExp(
    r'\b(?:WIRED|RF)(?:\s+SYSTEM)?(?:\s+STATUS)?\s*[:\-]?\s*(?:IS\s+)?(?:ARMED|DISARMED)\b',
  ).hasMatch(text);
  if (panelArmStatus) {
    debugPrint("Matched: systemStatus (wired/RF arm state)");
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

  if (isSystemResetMessage(body)) {
    debugPrint("Matched: alarmEvent");
    return SmsCategory.alarmEvent;
  }

  if (RegExp(
    r'\b(?:OPEN\s+HOOTER|(?:OPEN)?HOOTER\s*:?\s*(?:->\s*)?(OPEN|CLOSE|CLOSED|NORMAL|ON|OFF))\b',
    caseSensitive: false,
  ).hasMatch(body)) {
    debugPrint("Matched: healthStatus (hooter status)");
    return SmsCategory.healthStatus;
  }

  if ((text.contains('MAINS') ||
          text.contains('BATTERY') ||
          text.contains('SIGNAL') ||
          text.contains('VOLT') ||
          text.contains('HEALTH')) &&
      !text.contains('RESET')) {
    debugPrint("Matched: healthStatus");
    return SmsCategory.healthStatus;
  }

  /// System Status - Check for ARMED/DISARMED but ensure it's not part of an Alarm message
  if ((text.contains("ARMED") || text.contains("DISARMED")) &&
      !text.contains("ALARM") &&
      !text.contains("RESET")) {
    debugPrint("Matched: systemStatus");
    return SmsCategory.systemStatus;
  }

  debugPrint("Matched: unknown");
  return SmsCategory.unknown;
}

bool isCompleteHealthStatusMessage(String body) {
  final lines = body.split('\n');
  final hasHeader = lines.any((line) {
    final normalized = line.trim().toUpperCase();
    return normalized == 'DIGITALS ALERT' || normalized == 'DIGITALS ALERT:';
  });
  if (!hasHeader) return false;

  const requiredLabels = <String>[
    'MAINS POWER:',
    'SOLAR POWER:',
    'BATTERY:',
    'SIGNAL:',
    'SYSTEM:',
    'WIRED ALARM:',
    'RF ALARM:',
    'EXT ALARM:',
  ];
  return requiredLabels.every(
    (label) =>
        lines.any((line) => line.trimLeft().toUpperCase().startsWith(label)),
  );
}

bool isFormattedAlarmMessage(String body) {
  final lines = body
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (lines.isEmpty ||
      !RegExp(
        r'^DIGITALS\s+ALERT:?$',
        caseSensitive: false,
      ).hasMatch(lines.first)) {
    return false;
  }

  final hasDateTime = lines
      .skip(1)
      .any(
        (line) => RegExp(
          r'\d{1,2}[./-]\d{1,2}[./-]\d{2,4}\s+\d{1,2}:\d{2}(?::\d{2})?',
        ).hasMatch(line),
      );
  final alarmEvent = RegExp(r'^.+:\s*ALARM\s*->\s*.+$', caseSensitive: false);
  final fireSystemAlarm = RegExp(
    r'^.+:\s*ALARM\s*-\s*FIRE\s*->.*$',
    caseSensitive: false,
  );
  final systemAlarm = RegExp(r'^SYSTEM\b.*\bALARM\b.*$', caseSensitive: false);
  final hasAlarmEvent = lines.any(alarmEvent.hasMatch);
  final hasFireSystemAlarm = lines.any(fireSystemAlarm.hasMatch);
  final hasSystemAlarm = lines.any(systemAlarm.hasMatch);

  return hasFireSystemAlarm || hasSystemAlarm || (hasDateTime && hasAlarmEvent);
}

bool isSystemResetMessage(String body) {
  final text = body.toUpperCase();
  return text.contains("SYSTEM RESET") ||
      (text.contains("RESET") &&
          (text.contains("SYSTEM") ||
              text.contains("PANEL") ||
              text.contains("CQUR")));
}
