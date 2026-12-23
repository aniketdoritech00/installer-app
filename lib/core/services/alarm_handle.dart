import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NativeAlarmService {
  static const platform = MethodChannel('com.doritech.installer/alarm');

  /// Stops sound, finishes lock screen activity, and clears notifications
  static Future<void> stopActiveAlarm() async {
    try {
      await platform.invokeMethod('stopActiveAlarm');
    } catch (e) {
      debugPrint("Failed to stop native alarm: '$e'");
    }
  }
}
