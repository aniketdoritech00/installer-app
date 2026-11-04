import 'package:shared_preferences/shared_preferences.dart';

class ControlStatusPref {
  // Singleton pattern (optional, convenient)
  ControlStatusPref._privateConstructor();
  static final ControlStatusPref instance =
      ControlStatusPref._privateConstructor();
  static final String _key = 'confirmation';
  static final String _propertyKey = 'propertyChange';
  static final String _propertyTypeKey = 'propertyTypeKey';
  // Save a String value
  Future<void> saveString(String value) async {
    final pref = await SharedPreferences.getInstance();
    await pref.setString(_key, value);
  }

  Future<void> saveStringValue(String value) async {
    final pref = await SharedPreferences.getInstance();
    await pref.setString(_key, value);
  }

  // Get a String value
  Future<String?> getString() async {
    final pref = await SharedPreferences.getInstance();
    return pref.getString(_key);
  }

  // Optional: Remove a key
  Future<void> removeKey() async {
    final pref = await SharedPreferences.getInstance();
    await pref.remove(_key);
  }

  Future<void> savePropertyString(String value) async {
    final pref = await SharedPreferences.getInstance();
    await pref.setString(_propertyKey, value);
  }

  // Get a String value
  Future<String?> getPropertyString() async {
    final pref = await SharedPreferences.getInstance();
    return pref.getString(_propertyKey);
  }

  Future<void> savePropertyTypeString(String value) async {
    final pref = await SharedPreferences.getInstance();
    await pref.setString(_propertyTypeKey, value);
  }

  // Get a String value
  Future<String?> getPropertyTypeString() async {
    final pref = await SharedPreferences.getInstance();
    return pref.getString(_propertyTypeKey);
  }

  // Optional: Remove a key
  Future<void> removePropertyKey() async {
    final pref = await SharedPreferences.getInstance();
    await pref.remove(_propertyKey);
  }

  // Optional: Clear all preferences
  Future<void> clearAll() async {
    final pref = await SharedPreferences.getInstance();
    await pref.clear();
  }
}
