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

  // ---------------- REMOVE ----------------

  static Future<bool> remove(String key) async {
    return _instance.remove(key);
  }

  static Future<bool> clear() async {
    return _instance.clear();
  }
}

class PreferenceKeys {
  PreferenceKeys._();

  static const String entryDelay = "entryDelay";
  static const String entryExit = "entryExit";
  static const String alarmTime = "alarmTime";
}
