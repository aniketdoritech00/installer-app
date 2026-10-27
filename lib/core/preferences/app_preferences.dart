import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  static SharedPreferences? _pref;

  AppPreferences._();

  /// Initialize once in main()
  static Future<void> init() async {
    _pref = await SharedPreferences.getInstance();
    await _pref?.reload();
    await syncResponseTimeout();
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

  static const _responseTimeoutSecondsKey = 'response_timeout_seconds';

  static Future<void> syncResponseTimeout([int? seconds]) async {
    final timeoutSec = seconds ?? AppConstants.responseTimeoutSeconds;
    await put(_responseTimeoutSecondsKey, timeoutSec);
    debugPrint('[AppPreferences] Synced responseTimeoutSeconds => $timeoutSec');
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
    await put(_selectedSimSubId, subId);
    debugPrint('[AppPreferences] setSelectedSim saved subId => $subId');
  }

  /// Returns the persisted SIM subscription ID, or null if none is selected.
  static Future<int?> getSelectedSubId() async {
    if (_cachedSubId != null && _cachedSubId! > 0) return _cachedSubId;

    final dynamic val = _instance.get(_selectedSimSubId);
    if (val is int && val > 0) {
      _cachedSubId = val;
      return val;
    }
    if (val is String) {
      final parsed = int.tryParse(val);
      if (parsed != null && parsed > 0) {
        _cachedSubId = parsed;
        return parsed;
      }
    }

    // Fallback to SQLite sim_detail table
    try {
      final db = await AppDatabase.instance.database;
      final res = await db.query('sim_detail', limit: 1);
      if (res.isNotEmpty) {
        final subId = res.first['subscription_id'] as int?;
        if (subId != null && subId > 0) {
          _cachedSubId = subId;
          await put(_selectedSimSubId, subId);
          return subId;
        }
      }
    } catch (e) {
      debugPrint('[AppPreferences] getSelectedSubId DB fallback error: $e');
    }

    return null;
  }

  static Future<void> clear() async {
    _cachedSubId = null;
    await _instance.remove(_selectedSimSubId);
  }

  // ---------------- REMOVE ----------------

  static Future<bool> remove(String key) async {
    return _instance.remove(key);
  }

  // ─── Typed getters (preferred over raw get()) ─────────────────────────────

  /// Type-safe bool read. Never throws, returns [def] if key absent.
  static Future<bool> getBool(String key, {bool def = false}) async {
    final val = _instance.get(key);
    if (val is bool) return val;
    if (val is String) return val.toLowerCase() == 'true';
    return def;
  }

  /// Type-safe int read. Never throws, returns [def] if key absent.
  static Future<int> getInt(String key, {int def = 0}) async {
    final val = _instance.get(key);
    if (val is int) return val == 0 ? def : val;
    if (val is String) return int.tryParse(val) ?? def;
    return def;
  }

  /// Type-safe String read. Never throws, returns [def] if key absent.
  static Future<String> getString(String key, {String def = ''}) async {
    final val = _instance.get(key);
    if (val is String) return val;
    return def;
  }

  /// Type-safe nullable String read. Returns null if key absent.
  static Future<String?> getNullableString(String key) async {
    final val = _instance.get(key);
    if (val is String && val.isNotEmpty) return val;
    return null;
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

  static Future<void> setPendingAdminUser(String phone, String json) async {
    await put('pending_admin_user', json);
    await put('pending_admin_user_$phone', json);
  }

  static Future<String?> getPendingAdminUser(String phone) async {
    String? val = await get('pending_admin_user', '');
    if (val == null || val.isEmpty) {
      val = await get('pending_admin_user_$phone', '');
    }
    return val;
  }

  static Future<void> clearPendingAdminUser(String phone) async {
    await remove('pending_admin_user');
    await remove('pending_admin_user_$phone');
  }

  static Future<void> setLastPanelAlarmTime(String phone, DateTime time) async {
    final norm = normalizePhone(phone);
    await put('last_panel_alarm_time_$norm', time.toIso8601String());
  }

  static Future<DateTime?> getLastPanelAlarmTime(String phone) async {
    final norm = normalizePhone(phone);
    final val = await get('last_panel_alarm_time_$norm', '');
    if (val is String && val.isNotEmpty) {
      return DateTime.tryParse(val);
    }
    return null;
  }

  static Future<void> setAlarmTimeMismatch(
    String phone, {
    required String message,
    required int differenceSeconds,
    required String alarmTimeIso,
    required String deviceTimeIso,
  }) async {
    final norm = normalizePhone(phone);
    await put('mismatch_phone_$norm', phone);
    await put('mismatch_msg_$norm', message);
    await put('mismatch_diff_$norm', differenceSeconds);
    await put('mismatch_alarm_time_$norm', alarmTimeIso);
    await put('mismatch_device_time_$norm', deviceTimeIso);
  }

  static Future<Map<String, dynamic>?> getAlarmTimeMismatchMap(
    String phone,
  ) async {
    final norm = normalizePhone(phone);
    final p = await get('mismatch_phone_$norm', '');
    if (p == null || (p is String && p.isEmpty)) return null;

    final msg = await get('mismatch_msg_$norm', '');
    final diff = await get('mismatch_diff_$norm', 0);
    final alarmTimeStr = await get('mismatch_alarm_time_$norm', '');
    final deviceTimeStr = await get('mismatch_device_time_$norm', '');

    if (alarmTimeStr.isEmpty) return null;

    return {
      'phone': p.toString(),
      'message': msg.toString(),
      'differenceSeconds':
          diff is int ? diff : int.tryParse(diff.toString()) ?? 0,
      'alarmTime': alarmTimeStr.toString(),
      'deviceTime': deviceTimeStr.toString(),
    };
  }

  static Future<void> clearAlarmTimeMismatch(String phone) async {
    final norm = normalizePhone(phone);
    await remove('mismatch_phone_$norm');
    await remove('mismatch_msg_$norm');
    await remove('mismatch_diff_$norm');
    await remove('mismatch_alarm_time_$norm');
    await remove('mismatch_device_time_$norm');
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
