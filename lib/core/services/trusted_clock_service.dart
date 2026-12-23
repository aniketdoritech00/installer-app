import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ClockVerificationStatus {
  verified,
  offlineEstimate,
  timeMismatch,
  timeNotVerified,
}

class TrustedTimeResult {
  final DateTime trustedUtcTime;
  final DateTime trustedLocalTime;
  final DateTime deviceWallTime;
  final int differenceSeconds;
  final ClockVerificationStatus status;
  final DateTime? lastSuccessfulSync;
  final bool isOnline;

  const TrustedTimeResult({
    required this.trustedUtcTime,
    required this.trustedLocalTime,
    required this.deviceWallTime,
    required this.differenceSeconds,
    required this.status,
    required this.lastSuccessfulSync,
    required this.isOnline,
  });

  String get statusDisplay {
    switch (status) {
      case ClockVerificationStatus.verified:
        return 'Verified';
      case ClockVerificationStatus.offlineEstimate:
        return 'Offline Estimate';
      case ClockVerificationStatus.timeMismatch:
        return 'Time Mismatch';
      case ClockVerificationStatus.timeNotVerified:
        return 'Time Not Verified';
    }
  }

  DateTime getLiveTrustedLocalTime(DateTime currentDeviceTime) {
    final offset = trustedLocalTime.difference(deviceWallTime);
    return currentDeviceTime.add(offset);
  }
}

class TrustedClockService {
  static const MethodChannel _channel = MethodChannel(
    'com.doritech.installer/trusted_clock',
  );

  static const String _keyTrustedUtcMs = 'trusted_clock_utc_ms';
  static const String _keyTrustedElapsedMs = 'trusted_clock_elapsed_ms';
  static const String _keyLastSyncMs = 'trusted_clock_last_sync_ms';
  static const String _keyIsVerified = 'trusted_clock_is_verified';

  static const int maxAcceptableDifferenceSeconds = 15;

  /// Gets Android monotonic elapsed realtime in milliseconds.
  /// Falls back to DateTime.now().millisecondsSinceEpoch on error/non-Android.
  Future<int> getElapsedRealtime() async {
    try {
      final result = await _channel.invokeMethod<num>('getElapsedRealtime');
      if (result != null) {
        return result.toInt();
      }
    } catch (e) {
      // Fallback if platform channel fails
    }
    return DateTime.now().millisecondsSinceEpoch;
  }

  /// Save trusted UTC time and current monotonic elapsed reference.
  Future<void> saveTrustedTime(DateTime utcTime) async {
    final pref = await SharedPreferences.getInstance();
    final elapsedMs = await getElapsedRealtime();
    final nowMs = utcTime.toUtc().millisecondsSinceEpoch;

    await pref.setInt(_keyTrustedUtcMs, nowMs);
    await pref.setInt(_keyTrustedElapsedMs, elapsedMs);
    await pref.setInt(_keyLastSyncMs, DateTime.now().millisecondsSinceEpoch);
    await pref.setBool(_keyIsVerified, true);
  }

  /// Computes the estimated current trusted time using monotonic elapsed duration.
  /// Detects device reboot if current elapsed realtime is less than saved elapsed realtime.
  Future<TrustedTimeResult> getTrustedTime({required bool isOnline}) async {
    final pref = await SharedPreferences.getInstance();
    final savedUtcMs = pref.getInt(_keyTrustedUtcMs);
    final savedElapsedMs = pref.getInt(_keyTrustedElapsedMs);
    final lastSyncMs = pref.getInt(_keyLastSyncMs);
    final isVerified = pref.getBool(_keyIsVerified) ?? false;

    final currentElapsedMs = await getElapsedRealtime();
    final deviceWallTime = DateTime.now();

    // If never synced or not verified
    if (savedUtcMs == null || savedElapsedMs == null || !isVerified) {
      return TrustedTimeResult(
        trustedUtcTime: deviceWallTime.toUtc(),
        trustedLocalTime: deviceWallTime,
        deviceWallTime: deviceWallTime,
        differenceSeconds: 0,
        status: ClockVerificationStatus.timeNotVerified,
        lastSuccessfulSync: lastSyncMs != null
            ? DateTime.fromMillisecondsSinceEpoch(lastSyncMs)
            : null,
        isOnline: isOnline,
      );
    }

    // Reboot detection: monotonic clock reset or went backward
    if (currentElapsedMs < savedElapsedMs) {
      await pref.setBool(_keyIsVerified, false);
      return TrustedTimeResult(
        trustedUtcTime: deviceWallTime.toUtc(),
        trustedLocalTime: deviceWallTime,
        deviceWallTime: deviceWallTime,
        differenceSeconds: 0,
        status: ClockVerificationStatus.timeNotVerified,
        lastSuccessfulSync: lastSyncMs != null
            ? DateTime.fromMillisecondsSinceEpoch(lastSyncMs)
            : null,
        isOnline: isOnline,
      );
    }

    // Calculate estimated current time
    final elapsedDeltaMs = currentElapsedMs - savedElapsedMs;
    final estimatedUtcMs = savedUtcMs + elapsedDeltaMs;
    final trustedUtcTime = DateTime.fromMillisecondsSinceEpoch(
      estimatedUtcMs,
      isUtc: true,
    );
    final trustedLocalTime = trustedUtcTime.toLocal();

    // Compare with device wall clock
    final differenceSeconds = deviceWallTime
        .difference(trustedLocalTime)
        .abs()
        .inSeconds;

    ClockVerificationStatus status;
    if (differenceSeconds > maxAcceptableDifferenceSeconds) {
      status = ClockVerificationStatus.timeMismatch;
    } else if (isOnline) {
      status = ClockVerificationStatus.verified;
    } else {
      status = ClockVerificationStatus.offlineEstimate;
    }

    return TrustedTimeResult(
      trustedUtcTime: trustedUtcTime,
      trustedLocalTime: trustedLocalTime,
      deviceWallTime: deviceWallTime,
      differenceSeconds: differenceSeconds,
      status: status,
      lastSuccessfulSync: lastSyncMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastSyncMs)
          : null,
      isOnline: isOnline,
    );
  }

  /// Opens Android Date & Time settings.
  Future<bool> openDateSettings() async {
    try {
      final result = await _channel.invokeMethod<bool>('openDateSettings');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Clears trusted time state (e.g. on manual reset or severe discrepancy).
  Future<void> clearTrustedTime() async {
    final pref = await SharedPreferences.getInstance();
    await pref.remove(_keyTrustedUtcMs);
    await pref.remove(_keyTrustedElapsedMs);
    await pref.remove(_keyLastSyncMs);
    await pref.setBool(_keyIsVerified, false);
  }
}
