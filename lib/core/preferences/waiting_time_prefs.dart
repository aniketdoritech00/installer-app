import 'package:shared_preferences/shared_preferences.dart';

class WaitingTimePrefs {
  static const String _key = "waiting_time";

  Future<String?> getWaitingTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  Future<void> saveWaitingTime(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value);
  }

  Future<void> removeWaitingTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}