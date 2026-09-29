import 'package:di_cqur/core/utils/app_exports.dart';

/// Manages the 90-second Arm/Disarm and Silent-Mode pending timers,
/// including their SharedPreferences persistence keys.
///
/// Call [dispose] when the owning Cubit is closed.
class ControlTimerManager {
  Timer? _armDisarmTimer;
  Timer? _silentTimer;

  // ─── Arm / Disarm ────────────────────────────────────────────────────────────

  /// Starts (or restarts) the Arm/Disarm 90-second countdown.
  /// [onTimeout] is invoked when the timer fires.
  void startArmDisarmTimer(
    String phoneNo,
    void Function(String phoneNo) onTimeout, {
    int seconds = 90,
  }) {
    _armDisarmTimer?.cancel();
    _armDisarmTimer = Timer(
      Duration(seconds: seconds),
      () => onTimeout(phoneNo),
    );
  }

  void cancelArmDisarmTimer() => _armDisarmTimer?.cancel();

  Future<void> saveArmDisarmPending(
    String normalizedPhone, {
    required bool pending,
  }) async {
    await AppPreferences.put(
      '${PreferenceKeys.armDisarmPending}_$normalizedPhone',
      pending,
    );
    if (pending) {
      await AppPreferences.put(
        '${PreferenceKeys.armDisarmStartTime}_$normalizedPhone',
        DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  // ─── Silent Mode ─────────────────────────────────────────────────────────────

  /// Starts (or restarts) the Silent Mode 90-second countdown.
  void startSilentTimer(
    String phoneNo,
    void Function(String phoneNo) onTimeout, {
    int seconds = 90,
  }) {
    _silentTimer?.cancel();
    _silentTimer = Timer(
      Duration(seconds: seconds),
      () => onTimeout(phoneNo),
    );
  }

  void cancelSilentTimer() => _silentTimer?.cancel();

  Future<void> saveSilentPending(
    String normalizedPhone, {
    required bool pending,
  }) async {
    await AppPreferences.put(
      '${PreferenceKeys.silentModePending}_$normalizedPhone',
      pending,
    );
    if (pending) {
      await AppPreferences.put(
        '${PreferenceKeys.silentModeStartTime}_$normalizedPhone',
        DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  // ─── Lifecycle ───────────────────────────────────────────────────────────────

  /// Returns remaining seconds for an Arm/Disarm timer that was persisted
  /// to SharedPreferences, or `null` if the timer has already expired.
  Future<int?> armDisarmRemainingSeconds(String normalizedPhone) async {
    final bool isPending = await AppPreferences.get(
      '${PreferenceKeys.armDisarmPending}_$normalizedPhone',
      false,
    );
    if (!isPending) return null;

    final int startTime = await AppPreferences.get(
      '${PreferenceKeys.armDisarmStartTime}_$normalizedPhone',
      0,
    );
    final int elapsed =
        (DateTime.now().millisecondsSinceEpoch - startTime) ~/ 1000;
    return elapsed < 90 ? 90 - elapsed : null;
  }

  /// Returns remaining seconds for a Silent timer that was persisted
  /// to SharedPreferences, or `null` if the timer has already expired.
  Future<int?> silentRemainingSeconds(String normalizedPhone) async {
    final bool isPending = await AppPreferences.get(
      '${PreferenceKeys.silentModePending}_$normalizedPhone',
      false,
    );
    if (!isPending) return null;

    final int startTime = await AppPreferences.get(
      '${PreferenceKeys.silentModeStartTime}_$normalizedPhone',
      0,
    );
    final int elapsed =
        (DateTime.now().millisecondsSinceEpoch - startTime) ~/ 1000;
    return elapsed < 90 ? 90 - elapsed : null;
  }

  void dispose() {
    _armDisarmTimer?.cancel();
    _silentTimer?.cancel();
  }
}
