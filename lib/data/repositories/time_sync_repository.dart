import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:di_cqur/core/services/trusted_clock_service.dart';
import 'package:flutter/foundation.dart';
import 'package:ntp/ntp.dart';

class TimeSyncRepository {
  final TrustedClockService _trustedClockService;
  final Connectivity _connectivity;

  TimeSyncRepository({
    TrustedClockService? trustedClockService,
    Connectivity? connectivity,
  })  : _trustedClockService = trustedClockService ?? TrustedClockService(),
        _connectivity = connectivity ?? Connectivity();

  /// Check if device has potential network connection
  Future<bool> hasNetworkConnection() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any((result) => result != ConnectivityResult.none);
    } catch (e) {
      debugPrint('Connectivity check failed: $e');
      return false;
    }
  }

  /// Synchronize trusted time via NTP server with timeout and actual network verification.
  Future<TrustedTimeResult> synchronizeTime() async {
    final hasConnection = await hasNetworkConnection();
    if (!hasConnection) {
      throw Exception('No internet connection available for synchronization.');
    }

    try {
      // Fetch trusted NTP time in UTC
      final DateTime ntpTime = await NTP.now(
        lookUpAddress: 'pool.ntp.org',
        timeout: const Duration(seconds: 8),
      );

      // Save trusted time and monotonic reference
      await _trustedClockService.saveTrustedTime(ntpTime.toUtc());

      return await _trustedClockService.getTrustedTime(isOnline: true);
    } catch (e) {
      debugPrint('NTP synchronization failed: $e');
      // Fallback: try alternative NTP server or throw descriptive error
      try {
        final DateTime fallbackNtpTime = await NTP.now(
          lookUpAddress: 'time.google.com',
          timeout: const Duration(seconds: 6),
        );
        await _trustedClockService.saveTrustedTime(fallbackNtpTime.toUtc());
        return await _trustedClockService.getTrustedTime(isOnline: true);
      } catch (fallbackError) {
        debugPrint('Fallback NTP synchronization also failed: $fallbackError');
        throw Exception('Failed to synchronize time with NTP server. Please check internet connection.');
      }
    }
  }

  /// Get current trusted time result without triggering network request.
  Future<TrustedTimeResult> getCurrentTrustedTime() async {
    final hasConnection = await hasNetworkConnection();
    return await _trustedClockService.getTrustedTime(isOnline: hasConnection);
  }

  /// Open device date and time settings
  Future<bool> openDateSettings() async {
    return await _trustedClockService.openDateSettings();
  }
}
