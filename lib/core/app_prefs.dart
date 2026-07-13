import 'package:shared_preferences/shared_preferences.dart';

class AppPrefs {
  static const String _alarmFlagKey = "alarm_flag";
  static const String _syncTime = "sync_time";
  static const String _systemStatusKey = "system_status_value";

  /// Save bool flag
  // static Future<void> setAlarmFlag(bool value) async {
  //   final prefs = await SharedPreferences.getInstance();
  //   await prefs.setBool(_alarmFlagKey, value);
  // }

  static Future<void> saveAcknowledged(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, true);
  }

  static Future<bool> isAcknowledged(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? false;
  }

  /// Get bool flag
  static Future<void> setAlarmFlag(String phone, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('alarm_flag_$phone', value);
  }

  static Future<bool> getAlarmFlag(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('alarm_flag_$phone') ?? false;
  }

  static Future<void> clearAlarmFlag(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('alarm_flag_$phone');
  }

  // static Future<bool> getAlarmFlag() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   return prefs.getBool(_alarmFlagKey) ?? false;
  // }
  //
  // /// Clear flag (optional)
  // static Future<void> clearAlarmFlag() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   await prefs.remove(_alarmFlagKey);
  // }
  static Future<void> setSystemStatus(String phone, String status) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('system_status_$phone', status);
  }

  static Future<String> getSystemStatus(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('system_status_$phone') ?? '';
  }

  static Future<void> clearSystemStatus(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('system_status_$phone');
  }
  // static Future<String> getSystemStatus() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   return prefs.getString(_systemStatusKey) ?? '';
  // }
  //
  // /// Clear flag (optional)
  // static Future<void> clearSystemStatus() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   await prefs.remove(_systemStatusKey);
  // }

  /// Clear flag (optional)
  static Future<void> setSyncTime(String phone, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(phone, value);
  }

  static Future<String> getSyncTime(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(phone) ?? "Not Synced";
  }

  static Future<void> clearSyncTime(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(phone);
  }

  /// Clear flag (optional)
  static Future<void> setAlarmTime(String phone, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(phone, value);
  }

  static Future<String> getAlarmTime(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(phone) ?? "Not Synced";
  }

  static Future<void> clearAlarmTime(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(phone);
  }

  /// Clear flag (optional)
  static Future<void> setDelayTime(String phone, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(phone, value);
  }

  static Future<String> getDelayTime(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(phone) ?? "Not Synced";
  }

  static Future<void> clearDelayTime(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(phone);
  }
}
