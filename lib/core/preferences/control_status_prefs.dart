import 'package:shared_preferences/shared_preferences.dart';

class ControlStatusPrefs {
  // Singleton pattern (optional, convenient)
  ControlStatusPrefs._privateConstructor();
  static final ControlStatusPrefs instance =
      ControlStatusPrefs._privateConstructor();
  static final String _key = 'confirmation';
  static final String _propertyKey ='propertyChange';
  static final String _propertyTypeKey ='propertyTypeKey';
  // Save a String value
  Future<void> saveString(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value);
  }

  Future<void> saveStringValue(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value);
  }

  // Get a String value
  Future<String?> getString() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  // Optional: Remove a key
  Future<void> removeKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }


  Future<void> savePropertyString(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_propertyKey, value);
  }


  // Get a String value
  Future<String?> getPropertyString() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_propertyKey);
  }
  Future<void> savePropertyTypeString(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_propertyTypeKey, value);
  }

  // Get a String value
  Future<String?> getPropertyTypeString() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_propertyTypeKey);
  }
  // Optional: Remove a key
  Future<void> removePropertyKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_propertyKey);
  }

  // Optional: Clear all preferences
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }


}
