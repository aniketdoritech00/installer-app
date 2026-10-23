import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SaveProtectionMode {
  static const _prefix = 'Protection-';

  /// Save value
  Future<void> saveProtectionMode(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fullKey = '$_prefix$key';

      await prefs.setString(fullKey, value);

      debugPrint(" SAVED → key: $fullKey, value: $value");
    } catch (e) {
      debugPrint(" SAVE ERROR → key: $key, error: $e");
    }
  }

  /// Get value
  Future<String?> getProtectionMode(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final fullKey = '$_prefix$key';

      final value = prefs.getString(fullKey);

      debugPrint(" FETCH → key: $fullKey, value: $value");

      return value;
    } catch (e) {
      debugPrint(" FETCH ERROR → key: $key, error: $e");
      return null;
    }
  }

  /// Optional: Remove value
  Future<void> clearProtectionMode(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final fullKey = '$_prefix$key';

    await prefs.remove(fullKey);

    debugPrint("🗑️ REMOVED → key: $fullKey");
  }
}