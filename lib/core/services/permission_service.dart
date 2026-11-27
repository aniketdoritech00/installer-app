import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static const MethodChannel _channel = MethodChannel(
    'di_cqur/permission_service',
  );

  Future<int> getAndroidSdk() async {
    if (!Platform.isAndroid) {
      return 0;
    }

    try {
      final result = await _channel.invokeMethod<int>('getAndroidSdk');
      return result ?? 0;
    } catch (e) {
      debugPrint('[PermissionService] SDK error: $e');
      return 0;
    }
  }

  Future<bool> isInstalledFromPlayStore() async {
    if (!Platform.isAndroid) {
      return true;
    }

    try {
      final result = await _channel.invokeMethod<bool>(
        'isInstalledFromPlayStore',
      );

      return result ?? false;
    } catch (e) {
      debugPrint('[PermissionService] Install source error: $e');

      return false;
    }
  }

  Future<String?> getInstallerSource() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('getInstallerSource');
    } catch (e) {
      return null;
    }
  }

  Future<bool> isAdbInstall() async {
    final source = await getInstallerSource();
    return source == null || source == 'com.android.shell';
  }

  Future<bool> isSideLoaded() async {
    final playStore = await isInstalledFromPlayStore();
    final adb = await isAdbInstall();
    return !playStore && !adb;
  }

  Future<PermissionStatus> getStatus(Permission permission) async {
    try {
      return await permission.status;
    } catch (e) {
      debugPrint('[PermissionService] Status error: $e');
      return PermissionStatus.denied;
    }
  }

  Future<PermissionStatus> request(Permission permission) async {
    try {
      debugPrint('[PermissionService] Requesting $permission');

      return await permission.request();
    } catch (e) {
      debugPrint('[PermissionService] Request error: $e');

      return PermissionStatus.denied;
    }
  }

  Future<bool> shouldShowRequestRationale(Permission permission) async {
    if (!Platform.isAndroid) {
      return false;
    }

    try {
      return await permission.shouldShowRequestRationale;
    } catch (e) {
      debugPrint('[PermissionService] Rationale error: $e');

      return false;
    }
  }

  /// True only when: Android 13+, app is side loaded (not Play Store),
  /// AND the native "Restricted settings" AppOps check says it's blocked.
  /// This is the real gate for whether SMS-related permission requests
  /// will silently fail.
  Future<bool> isRestrictedSettingsActive() async {
    if (!Platform.isAndroid) return false;

    final sdk = await getAndroidSdk();
    if (sdk < 33) return false;

    try {
      final allowed = await _channel.invokeMethod<bool>(
        'isRestrictedPermissionAllowed',
      );

      final source = await getInstallerSource();
      final sideLoaded = await isSideLoaded();

      debugPrint('[PermissionService] --- Permission Audit ---');
      debugPrint('[PermissionService] Android SDK: $sdk');
      debugPrint('[PermissionService] Native Allowed: $allowed');
      debugPrint('[PermissionService] Installer Source: $source');
      debugPrint('[PermissionService] Side Loaded (Real): $sideLoaded');

      // If native check says it's restricted (allowed = false), we trust it.
      // Side loaded check here is now smarter: it excludes ADB.
      final isRestricted = !(allowed ?? true) && (sideLoaded || source == null);

      debugPrint(
        '[PermissionService] Calculated Restricted Active: $isRestricted',
      );
      debugPrint('[PermissionService] -------------------------');

      return isRestricted;
    } catch (e) {
      debugPrint('[PermissionService] Restricted check error: $e');
      return false;
    }
  }

  Future<bool> shouldShowSmsRestrictedSettings() async {
    return isRestrictedSettingsActive();
  }

  Future<void> openRestrictedSettings() async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      var result = await _channel.invokeMethod('openRestrictedSettingsHelp');
      debugPrint('[PermissionService] Restricted settings: $result');
    } catch (e) {
      debugPrint('[PermissionService] Restricted settings error: $e');

      await openAppSettings();
    }
  }

  Future<bool> isBatteryOptimizationIgnored() async {
    if (!Platform.isAndroid) {
      return true;
    }

    try {
      return (await Permission.ignoreBatteryOptimizations.status).isGranted;
    } catch (e) {
      debugPrint('[PermissionService] Battery status error: $e');

      return false;
    }
  }

  Future<PermissionStatus> requestBatteryOptimization() async {
    if (!Platform.isAndroid) {
      return PermissionStatus.granted;
    }

    try {
      return await Permission.ignoreBatteryOptimizations.request();
    } catch (e) {
      debugPrint('[PermissionService] Battery request error: $e');

      return PermissionStatus.denied;
    }
  }

  Future<bool> canUseFullScreenIntent() async {
    if (!Platform.isAndroid) {
      return true;
    }

    try {
      final result = await _channel.invokeMethod<bool>(
        'canUseFullScreenIntent',
      );

      return result ?? true;
    } catch (e) {
      debugPrint('[PermissionService] FSI status error: $e');

      return true;
    }
  }

  Future<void> openFullScreenIntentSettings() async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      await _channel.invokeMethod('openFullScreenIntentSettings');
    } catch (e) {
      debugPrint('[PermissionService] FSI settings error: $e');

      await openAppSettings();
    }
  }

  Future<bool> openAppSettingsAction() async {
    try {
      return await openAppSettings();
    } catch (e) {
      debugPrint('[PermissionService] App settings error: $e');

      return false;
    }
  }
}
