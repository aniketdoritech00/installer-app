import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';

/// The resolved status snapshot returned by [ControlStatusResolver.resolve].
class ControlStatusResult {
  final bool isArmed;
  final bool isArmingDisarming;
  final bool armingDisarmingFailed;
  final bool isSilentLoading;
  final bool silentFailed;
  final bool isSilent;
  final String statusString;
  final DeviceStatus? deviceStatus;

  const ControlStatusResult({
    required this.isArmed,
    required this.isArmingDisarming,
    required this.armingDisarmingFailed,
    required this.isSilentLoading,
    required this.silentFailed,
    required this.isSilent,
    required this.statusString,
    this.deviceStatus,
  });
}

/// Reads SharedPreferences and the local DB to compute the authoritative
/// arm/disarm + silent-mode status for a given device phone number.
///
/// This class contains no Cubit/emit calls — it is a pure async resolver.
class ControlStatusResolver {
  final DeviceStatusRepository deviceStatusRepository;

  const ControlStatusResolver({required this.deviceStatusRepository});

  Future<ControlStatusResult> resolve({
    required String phoneNo,
    required Future<void> Function(String normalizedPhone, bool pending)
    saveArmDisarmPending,
    required Future<void> Function(String normalizedPhone, bool pending)
    saveSilentPending,
    required void Function(String phoneNo, int remainingSeconds)
    restartArmDisarmTimer,
    required void Function(String phoneNo, int remainingSeconds)
    restartSilentTimer,
    required void Function() cancelArmDisarmTimer,
    required void Function() cancelSilentTimer,
    // Manual overrides (for SMS-response callbacks)
    bool? manualIsArmed,
    bool? manualIsPending,
    bool? manualHasFailed,
    bool? manualIsSilentLoading,
    String? body,
  }) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);

    // Arm/disarm is unknown until this panel has reported a real state.
    var statusString = 'UNKNOWN';
    final armStatusKnownKey = 'arm_disarm_status_known_$normalized';

    // ── 2. Arm/Disarm state ───────────────────────────────────────────────────
    bool isArmed;
    if (manualIsArmed != null) {
      isArmed = manualIsArmed;
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}$normalized',
        isArmed,
      );
      await AppPreferences.put(
        '${PreferenceKeys.prePanicArmState}_$normalized',
        isArmed,
      );
      await AppPreferences.put(armStatusKnownKey, true);
    } else {
      isArmed = await AppPreferences.get(
        '${PreferenceKeys.isArmDisarm}$normalized',
        false,
      );
    }

    // ── 3. SMS body → update DB + derive arm state ────────────────────────────
    if (!(manualIsPending ?? true)) {
      String extractedStatus = '';
      if (body != null && body.isNotEmpty) {
        final parsed = SmsParser.parseSmsResponse(0, phoneNo, body);
        extractedStatus = parsed.systemStatus;
        if (extractedStatus.isEmpty) {
          extractedStatus = AppUtils.cleanSystemStatusBody(body);
        }
      }

      await deviceStatusRepository.updateLatestStatus(
        phoneNo: phoneNo,
        systemStatus: extractedStatus,
      );

      if (extractedStatus.isNotEmpty) {
        await AppPreferences.setSystemStatus(normalized, extractedStatus);
      }
    }

    // ── 4. DB fallback ────────────────────────────────────────────────────────
    DeviceStatus? deviceStatus = await deviceStatusRepository.getLatestByPhone(
      phoneNo,
    );

    String? resolvedDbArmState;
    if (deviceStatus != null) {
      final systemState = AppUtils.cleanSystemStatusBody(
        deviceStatus.systemStatus,
      );
      final wiredState = AppUtils.cleanSystemStatusBody(
        deviceStatus.wiredStatus,
      );
      final sysStatus = systemState == 'ARMED' || systemState == 'DISARMED'
          ? systemState
          : wiredState == 'ARMED' || wiredState == 'DISARMED'
          ? wiredState
          : systemState;

      if (sysStatus == 'ARMED' || sysStatus == 'DISARMED') {
        resolvedDbArmState = sysStatus;
        statusString = sysStatus;
        await AppPreferences.put(armStatusKnownKey, true);
        if (manualIsArmed == null) {
          isArmed = sysStatus == 'ARMED';
          await AppPreferences.put(
            '${PreferenceKeys.isArmDisarm}$normalized',
            isArmed,
          );
          await AppPreferences.put(
            '${PreferenceKeys.prePanicArmState}_$normalized',
            isArmed,
          );
        }
      } else if (manualIsArmed == null && sysStatus == 'RESET') {
        final bool prePanicIsArmed = await AppPreferences.get(
          '${PreferenceKeys.prePanicArmState}_$normalized',
          await AppPreferences.get(
            '${PreferenceKeys.isArmDisarm}$normalized',
            false,
          ),
        );
        isArmed = prePanicIsArmed;
        await AppPreferences.put(
          '${PreferenceKeys.isArmDisarm}$normalized',
          prePanicIsArmed,
        );
      } else if (manualIsArmed == null && sysStatus == 'PANIC') {
        isArmed = await AppPreferences.get(
          '${PreferenceKeys.isArmDisarm}$normalized',
          false,
        );
      }

      final persistedSystemStatus =
          resolvedDbArmState ?? deviceStatus.systemStatus;
      if (persistedSystemStatus.isNotEmpty) {
        await AppPreferences.setSystemStatus(normalized, persistedSystemStatus);
      }
    }

    var hasKnownArmStatus = await AppPreferences.get(armStatusKnownKey, false);
    final savedSystemStatus = AppUtils.cleanSystemStatusBody(
      await AppPreferences.getSystemStatus(normalized),
    );
    if (savedSystemStatus == 'ARMED' || savedSystemStatus == 'DISARMED') {
      hasKnownArmStatus = true;
      await AppPreferences.put(armStatusKnownKey, true);
      if (manualIsArmed == null && resolvedDbArmState == null) {
        isArmed = savedSystemStatus == 'ARMED';
        await AppPreferences.put(
          '${PreferenceKeys.isArmDisarm}$normalized',
          isArmed,
        );
      }
    }
    statusString = hasKnownArmStatus
        ? (isArmed ? 'ARMED' : 'DISARMED')
        : 'UNKNOWN';

    // Fallback DeviceStatus when DB has no record or empty systemStatus
    if (deviceStatus == null || deviceStatus.systemStatus.isEmpty) {
      final fallbackStatus = await AppPreferences.getSystemStatus(normalized);
      final existing = deviceStatus;
      deviceStatus = existing != null
          ? existing.copyWith(
              mainsPower: existing.mainsPower.isNotEmpty
                  ? existing.mainsPower
                  : 'NA',
              solarPower: existing.solarPower.isNotEmpty
                  ? existing.solarPower
                  : 'NA',
              battery: existing.battery.isNotEmpty ? existing.battery : 'NA',
              signal: existing.signal.isNotEmpty ? existing.signal : 'NA',
              systemStatus: fallbackStatus,
              receivedAt: existing.receivedAt.isNotEmpty
                  ? existing.receivedAt
                  : DateTime.now().toIso8601String(),
            )
          : DeviceStatus(
              phoneNo: phoneNo,
              mainsPower: 'NA',
              solarPower: 'NA',
              battery: 'NA',
              signal: 'NA',
              systemStatus: fallbackStatus,
              wiredStatus: '',
              rfStatus: '',
              wiredAlarm: '',
              rfAlarm: '',
              extAlarm: '',
              receivedAt: 'NA',
            );
    }

    final currentSystemStatus = AppUtils.cleanSystemStatusBody(
      deviceStatus.systemStatus,
    );
    if (currentSystemStatus.isEmpty ||
        currentSystemStatus == 'NORMAL' ||
        currentSystemStatus == 'RESET' ||
        currentSystemStatus == 'UNKNOWN') {
      deviceStatus = deviceStatus.copyWith(
        systemStatus: hasKnownArmStatus ? statusString : '',
      );
    }

    // ── 5. Arm/Disarm pending / still-loading ─────────────────────────────────
    bool isPending =
        manualIsPending ??
        await AppPreferences.get(
          '${PreferenceKeys.armDisarmPending}_$normalized',
          false,
        );

    // Safety: if target state already matches current, cancel pending
    final dynamic targetStateVal = await AppPreferences.get(
      '${PreferenceKeys.armDisarmTargetState}_$normalized',
      null,
    );
    if (targetStateVal is bool && targetStateVal == isArmed && isPending) {
      isPending = false;
      await saveArmDisarmPending(normalized, false);
    }

    bool stillLoading = false;
    if (isPending) {
      final int startTime = await AppPreferences.get(
        '${PreferenceKeys.armDisarmStartTime}_$normalized',
        0,
      );
      final int elapsed =
          (DateTime.now().millisecondsSinceEpoch - startTime) ~/ 1000;
      final int totalTimeout = AppConstants.getTotalTimeoutSeconds();
      if (elapsed < totalTimeout) {
        stillLoading = true;
        restartArmDisarmTimer(phoneNo, totalTimeout - elapsed);
      } else {
        await saveArmDisarmPending(normalized, false);
      }
    }

    if (manualIsPending == false) stillLoading = false;
    if (!stillLoading) cancelArmDisarmTimer();

    // ── 6. Failure state ──────────────────────────────────────────────────────
    final bool hasFailed =
        manualHasFailed ??
        await AppPreferences.get(
          '${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized',
          false,
        );

    // ── 7. Silent Mode pending ────────────────────────────────────────────────
    bool isSilentPending =
        manualIsSilentLoading ??
        await AppPreferences.get(
          '${PreferenceKeys.silentModePending}_$normalized',
          false,
        );

    bool stillSilentLoading = false;
    if (isSilentPending) {
      final int startTime = await AppPreferences.get(
        '${PreferenceKeys.silentModeStartTime}_$normalized',
        0,
      );
      final int elapsed =
          (DateTime.now().millisecondsSinceEpoch - startTime) ~/ 1000;
      final int totalTimeout = AppConstants.getTotalTimeoutSeconds();
      if (elapsed < totalTimeout) {
        stillSilentLoading = true;
        restartSilentTimer(phoneNo, totalTimeout - elapsed);
      } else {
        await saveSilentPending(normalized, false);
      }
    }

    if (!stillSilentLoading) cancelSilentTimer();

    final bool silentFailed = await AppPreferences.get(
      '${PreferenceKeys.silentModeLastAttemptFailed}_$normalized',
      false,
    );

    final bool isSilent = await AppPreferences.get(
      '${PreferenceKeys.isSilentMode}$normalized',
      false,
    );

    debugPrint(
      '[StatusResolver] isArmed=$isArmed '
      'isArmingDisarming=$stillLoading '
      'hasFailed=$hasFailed '
      'isSilentLoading=$stillSilentLoading '
      'phone=$normalized',
    );

    return ControlStatusResult(
      isArmed: isArmed,
      isArmingDisarming: stillLoading,
      armingDisarmingFailed: hasFailed,
      isSilentLoading: stillSilentLoading,
      silentFailed: silentFailed,
      isSilent: isSilent,
      statusString: statusString,
      deviceStatus: deviceStatus,
    );
  }
}
