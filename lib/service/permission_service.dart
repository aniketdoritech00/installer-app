import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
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

  Future<bool> isSideloaded() async {
    return !(await isInstalledFromPlayStore());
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

  Future<bool> isSmsPermissionRestricted() async {
    return false;
  }

  Future<bool> shouldShowSmsRestrictedSettings() async {
    return false;
  }

  Future<void> openRestrictedSettings() async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      await _channel.invokeMethod('openRestrictedSettingsHelp');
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

  Future<bool> isOverlayGranted() async {
    if (!Platform.isAndroid) {
      return true;
    }

    try {
      return await FlutterOverlayWindow.isPermissionGranted();
    } catch (e) {
      debugPrint('[PermissionService] Overlay status error: $e');

      return false;
    }
  }

  Future<bool> requestOverlay() async {
    if (!Platform.isAndroid) {
      return true;
    }

    try {
      final result = await FlutterOverlayWindow.requestPermission();

      return result ?? false;
    } catch (e) {
      debugPrint('[PermissionService] Overlay request error: $e');

      return false;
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
