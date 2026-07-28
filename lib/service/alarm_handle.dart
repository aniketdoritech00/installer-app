import 'package:flutter/services.dart';

class NativeAlarmService {
  static const platform = MethodChannel('com.doritech.di_cqur/alarm');

  /// Stops sound, finishes lockscreen activity, and clears notifications
  static Future<void> stopActiveAlarm() async {
    try {
      await platform.invokeMethod('stopActiveAlarm');
    } on PlatformException catch (e) {
      print("Failed to stop native alarm: '${e.message}'");
    }
  }
}