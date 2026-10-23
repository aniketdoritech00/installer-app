import 'package:shared_preferences/shared_preferences.dart';

import 'package:di_cqur/data/models/schedule_model.dart';

class SchedulePrefs {
  static String _key(String simNumber) => 'schedule_$simNumber';

  static String _controlKey(String simNumber) => '_controlKey$simNumber';

  static Future<void> saveSchedules({
    required String simNumber,
    required List<ScheduleModel> schedules,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(simNumber), ScheduleModel.encode(schedules));
  }

  static Future<void> setAutoSwitchControl({
    required String simNumber,
    required bool isAutoModeEnabled,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_controlKey(simNumber), isAutoModeEnabled);
  }

  static Future<bool> getAutoSwitchControl({required String simNumber}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_controlKey(simNumber)) ?? false;
  }

  static Future<List<ScheduleModel>> getSchedules(String simNumber) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_key(simNumber));
    if (data == null || data.isEmpty) {
      return [];
    }
    return ScheduleModel.decode(data);
  }

  static Future<void> clearSchedules(String simNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(simNumber));
  }
}
