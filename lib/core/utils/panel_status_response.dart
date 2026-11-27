import 'package:di_cqur/core/utils/sms_detector.dart';

/// Returns true for either supported complete panel-health SMS layout.
///
/// Legacy panels report Wired/RF/Ext Alarm fields. Newer reports return
/// Silence, Hooter, Wired Zone, and RF Zone fields instead.
bool isPanelHealthStatusResponseMessage(String body) {
  if (isCompleteHealthStatusMessage(body)) return true;

  final lines = body.split(RegExp(r'\r?\n'));
  final hasHeader = lines.any((line) {
    final normalized = line.trim().toUpperCase();
    return normalized == 'DIGITALS ALERT' || normalized == 'DIGITALS ALERT:';
  });
  if (!hasHeader) return false;

  bool hasReportedValue(String label) {
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trimLeft();
      if (!line.toUpperCase().startsWith(label)) continue;

      final inlineValue = line.substring(label.length).trim();
      if (inlineValue.isNotEmpty) return true;

      if (i + 1 < lines.length) {
        final nextLine = lines[i + 1].trim();
        if (nextLine.isNotEmpty && !nextLine.contains(':')) return true;
      }
    }
    return false;
  }

  const requiredLabels = <String>[
    'MAINS POWER:',
    'SOLAR POWER:',
    'BATTERY:',
    'SIGNAL:',
    'SYSTEM:',
    'SILENCE:',
    'HOOTER:',
    'WIRED ZONE:',
    'RF ZONE:',
  ];
  return requiredLabels.every(hasReportedValue);
}
