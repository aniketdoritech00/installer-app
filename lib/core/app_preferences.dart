import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  static const String _alarmFlagKey = "alarm_flag";
  static const String _syncTime = "sync_time";
  static const String _systemStatusKey = "system_status_value";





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

  static Future<void> setSyncStartTime(String phone, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sync_start_time_$phone', value);
  }

  static Future<String?> getSyncStartTime(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('sync_start_time_$phone');
  }

  static Future<void> setUpdatedUserGroups(String phone, String json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('updated_user_groups_$phone', json);
  }

  static Future<String?> getUpdatedUserGroups(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('updated_user_groups_$phone');
  }
}
