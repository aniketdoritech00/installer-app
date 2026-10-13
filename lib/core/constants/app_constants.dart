/// Centralized constants for command queuing, timeout durations, and retries.
class AppConstants {
  AppConstants._();

  /// Default wait duration in seconds for each panel SMS response attempt (10 seconds).
  static const int responseTimeoutSeconds = 90;

  /// Default wait duration in milliseconds for single attempt timeout (10,000 ms).
  static const int responseTimeoutMs = responseTimeoutSeconds * 1000;

  /// Single attempt timeout [Duration] object (10 seconds).
  static const Duration responseTimeoutDuration = Duration(
    seconds: responseTimeoutSeconds,
  );

  /// Maximum send attempts for standard commands (1 initial + 2 retries = 3 attempts).
  static const int defaultMaxAttempts = 3;

  /// Default priority for standard commands.
  static const int defaultPriority = 0;

  /// Dynamic total timeout calculation in seconds: (responseTimeoutSeconds * maxAttempts).
  /// e.g. 10 sec * 3 attempts = 30 seconds total duration.
  static int getTotalTimeoutSeconds({int? maxAttempts}) {
    final attempts = maxAttempts ?? defaultMaxAttempts;
    return responseTimeoutSeconds * attempts;
  }

  /// Dynamic total timeout [Duration] object for total attempts (e.g. 30 seconds).
  static Duration getTotalTimeoutDuration({int? maxAttempts}) {
    return Duration(seconds: getTotalTimeoutSeconds(maxAttempts: maxAttempts));
  }
}
