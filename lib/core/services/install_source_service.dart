import 'package:flutter/services.dart';

class InstallSourceService {
  static const _channel = MethodChannel('com.doritech.installer/install_source');

  static bool? _cachedResult;

  /// Returns true if installed via Play Store, false if side loaded,
  /// null if the check itself failed (treat as unknown -> be conservative).
  static Future<bool?> isInstalledFromPlayStore() async {
    if (_cachedResult != null) return _cachedResult;
    try {
      final result = await _channel.invokeMethod<bool>(
        'isInstalledFromPlayStore',
      );
      _cachedResult = result;
      return result;
    } on PlatformException {
      return null;
    }
  }
}
