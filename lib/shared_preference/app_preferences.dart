import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  static SharedPreferences? _pref;

  AppPreferences._();

  /// Initialize once in main()
  static Future<void> init() async {
    _pref = await SharedPreferences.getInstance();
    await _pref?.reload();
  }

  static Future<void> reload() async {
    await _pref?.reload();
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

    if (value == null) return defaultValue;
    return value;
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

  static String normalizePhone(String phone) {
    String clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length > 10) {
      clean = clean.substring(clean.length - 10);
    }
    return clean;
  }

  // ---------------- SYSTEM STATUS (Helper) ----------------

  static Future<void> setSystemStatus(String phone, String status) async {
    await put('system_status_$phone', status);
  }

  static Future<String> getSystemStatus(String phone) async {
    return await get('system_status_$phone', '');
  }

  static Future<void> clearSystemStatus(String phone) async {
    await remove('system_status_$phone');
  }

  static Future<void> setUpdatedUserGroups(String phone, String json) async {
    await put('updated_user_groups_$phone', json);
  }

  static Future<String?> getUpdatedUserGroups(String phone) async {
    return await get('updated_user_groups_$phone', '');
  }

  static Future<void> addUpdatedUserGroup(
    String phone,
    int groupIndex,
    Map<String, dynamic> data,
  ) async {
    final current = await getUpdatedUserGroups(phone);
    Map<String, dynamic> decoded = {};
    if (current != null && current.isNotEmpty) {
      try {
        decoded = jsonDecode(current);
      } catch (_) {}
    }
    decoded[groupIndex.toString()] = data;
    await setUpdatedUserGroups(phone, jsonEncode(decoded));
  }

  static Future<void> setSyncTime(String phone, String value) async {
    await put(phone, value);
  }

  static Future<String> getSyncTime(String phone) async {
    return await get(phone, "Not Synced");
  }

  static Future<void> clearSyncTime(String phone) async {
    await remove(phone);
  }

  static Future<void> setSyncStartTime(String phone, String value) async {
    await put('sync_start_time_$phone', value);
  }

  static Future<String?> getSyncStartTime(String phone) async {
    return await get('sync_start_time_$phone', '');
  }

  static Future<void> setSyncResult(String phone, String result) async {
    await put('sync_result_$phone', result);
  }

  static Future<String?> getSyncResult(String phone) async {
    return await get('sync_result_$phone', '');
  }

  static Future<void> setPendingPasscode(String phone, String pin) async {
    await put('pending_passcode_$phone', pin);
  }

  static Future<String?> getPendingPasscode(String phone) async {
    return await get('pending_passcode_$phone', '');
  }
}

class PreferenceKeys {
  PreferenceKeys._();

  static const String entryDelay = "entryDelay";
  static const String entryExit = "entryExit";
  static const String alarmTime = "alarmTime";
  static const String isArmDisarm = "isArmDisarm";
  static const String isSilentMode = "isSilentMode";
  static const String silentModePending = "silentModePending";
  static const String silentModeStartTime = "silentModeStartTime";
  static const String silentModeLastAttemptFailed =
      "silentModeLastAttemptFailed";
  static const String armDisarmPending = "armDisarmPending";
  static const String armDisarmStartTime = "armDisarmStartTime";
  static const String armDisarmLastAttemptFailed = "armDisarmLastAttemptFailed";
  static const String prePanicArmState = "prePanicArmState";
  static const String armDisarmTargetState = "armDisarmTargetState";
  static const String armDisarmIsRetry = "armDisarmIsRetry";
}
