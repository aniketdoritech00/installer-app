import 'package:di_cqur/core/utils/app_exports.dart';

class AlarmTimeMismatchEvent {
  final String phone;
  final String message;
  final int differenceSeconds;
  final DateTime alarmTime;
  final DateTime deviceTime;

  const AlarmTimeMismatchEvent({
    required this.phone,
    required this.message,
    required this.differenceSeconds,
    required this.alarmTime,
    required this.deviceTime,
  });
}

class AlarmTimeMismatchNotifier {
  static const int minimumMismatchSeconds = 15 * 60;
  static final StreamController<AlarmTimeMismatchEvent?> _controller =
      StreamController<AlarmTimeMismatchEvent?>.broadcast();

  static final Map<String, AlarmTimeMismatchEvent> _latestMismatches = {};

  static Stream<AlarmTimeMismatchEvent?> get onMismatchStream =>
      _controller.stream;

  static bool phonesMatch(String phone1, String phone2) {
    final n1 = AppPreferences.normalizePhone(phone1);
    final n2 = AppPreferences.normalizePhone(phone2);
    if (n1.isEmpty || n2.isEmpty) return false;
    final sub1 = n1.length > 10 ? n1.substring(n1.length - 10) : n1;
    final sub2 = n2.length > 10 ? n2.substring(n2.length - 10) : n2;
    return sub1 == sub2;
  }

  static Future<AlarmTimeMismatchEvent?> getLatest(String phone) async {
    if (phone.isEmpty) return null;

    // Check in-memory first
    for (final entry in _latestMismatches.entries) {
      if (phonesMatch(entry.key, phone)) {
        return entry.value;
      }
    }

    // Fallback to persisted SharedPreferences
    try {
      await AppPreferences.reload();
      final map = await AppPreferences.getAlarmTimeMismatchMap(phone);
      if (map != null) {
        final event = AlarmTimeMismatchEvent(
          phone: map['phone'] as String,
          message: map['message'] as String,
          differenceSeconds: map['differenceSeconds'] as int,
          alarmTime:
              DateTime.tryParse(map['alarmTime'] as String) ?? DateTime.now(),
          deviceTime:
              DateTime.tryParse(map['deviceTime'] as String) ?? DateTime.now(),
        );
        final norm = AppPreferences.normalizePhone(phone);
        _latestMismatches[norm] = event;
        return event;
      }
    } catch (e) {
      debugPrint("Failed to retrieve latest alarm time mismatch for phone: $e");
    }

    return null;
  }

  static Future<void> notifyMismatch(AlarmTimeMismatchEvent event) async {
    if (event.phone.isNotEmpty) {
      final norm = AppPreferences.normalizePhone(event.phone);
      _latestMismatches[norm] = event;
      await AppPreferences.setAlarmTimeMismatch(
        event.phone,
        message: event.message,
        differenceSeconds: event.differenceSeconds,
        alarmTimeIso: event.alarmTime.toIso8601String(),
        deviceTimeIso: event.deviceTime.toIso8601String(),
      );
    }
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  static Future<void> clearMismatch(String phone) async {
    if (phone.isEmpty) return;
    _latestMismatches.removeWhere((key, _) => phonesMatch(key, phone));
    await AppPreferences.clearAlarmTimeMismatch(phone);
    if (!_controller.isClosed) {
      _controller.add(null);
    }
  }
}
