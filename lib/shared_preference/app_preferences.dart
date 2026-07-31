import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  static SharedPreferences? _pref;

  AppPreferences._();

  /// Initialize once in main()
  static Future<void> init() async {
    _pref = await SharedPreferences.getInstance();
  }

  static SharedPreferences get _instance {
    if (_pref == null) {
      throw Exception("AppPreferences not initialized. Call init() in main()");
    }
    return _pref!;
  }

  // ---------------- SAVE ----------------

  static Future<bool> put(String key, dynamic value) async {
    final pref = _instance;

    if (value is int) {
      return pref.setInt(key, value);
    } else if (value is bool) {
      return pref.setBool(key, value);
    } else if (value is double) {
      return pref.setDouble(key, value);
    } else if (value is List<String>) {
      return pref.setStringList(key, value);
    } else {
      return pref.setString(key, value.toString());
    }
  }

  // ---------------- GET (SAFE) ----------------

  static Future<dynamic> get(String key, dynamic defaultValue) async {
    final pref = _instance;

    final value = pref.get(key);

    if (defaultValue is int) {
      if (value is int) return value == 0 ? defaultValue : value;
      if (value is String) return int.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    if (defaultValue is double) {
      if (value is double) return value;
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    if (defaultValue is bool) {
      if (value is bool) return value;
      if (value is String) return value.toLowerCase() == "true";
      return defaultValue;
    }

    if (defaultValue is List<String>) {
      return pref.getStringList(key) ?? defaultValue;
    }

    return pref.getString(key) ?? defaultValue;
  }

  static const _selectedSimSubId = 'selected_sim_sub_id';
  static int? _cachedSubId;

  /// Call this from your SIM selection UI when user picks a SIM.
  static Future<void> setSelectedSim(int subId) async {
    _cachedSubId = subId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_selectedSimSubId, subId);
  }

  /// Call this from anywhere you need to know which SIM is selected.
  static Future<int?> getSelectedSubId() async {
    if (_cachedSubId != null) return _cachedSubId;
    final prefs = await SharedPreferences.getInstance();
    _cachedSubId = prefs.getInt(_selectedSimSubId);
    return _cachedSubId;
  }

  static Future<void> clear() async {
    _cachedSubId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_selectedSimSubId);
  }



  // ---------------- REMOVE ----------------

  static Future<bool> remove(String key) async {
    return _instance.remove(key);
  }


}

class PreferenceKeys {
  PreferenceKeys._();

  static const String entryDelay = "entryDelay";
  static const String entryExit = "entryExit";
  static const String alarmTime = "alarmTime";
}
