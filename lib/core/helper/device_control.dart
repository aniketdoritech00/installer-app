import 'package:di_cqur/core/preferences/control_status_prefs.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';

class DeviceControl {
  final DeviceStatusRepository _statusRepo;

  DeviceControl({DeviceStatusRepository? statusRepo})
      : _statusRepo = statusRepo ?? DeviceStatusRepository();

  Future<void> deviceControlFun(
    String body,
    String phone, {
    ControlCubit? controlCubit,
  }) async {
    final normalizedPhone = AppPreferences.normalizePhone(phone);
    await AppPreferences.setSystemStatus(normalizedPhone, body);
    await ControlStatusPrefs.instance.saveString(body);

    final bool isPending = await AppPreferences.get(
      "${PreferenceKeys.armDisarmPending}_$normalizedPhone",
      false,
    );
    final upperBody = body.toUpperCase();
    bool isArmedDisarmedMsg = false;
    bool? newIsArmed;

    if (upperBody.contains("WIRED ARMED")) {
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}${normalizedPhone}_wired',
        true,
      );
      isArmedDisarmedMsg = true;
    } else if (upperBody.contains("WIRED DISARMED")) {
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}${normalizedPhone}_wired',
        false,
      );
      isArmedDisarmedMsg = true;
    }

    if (upperBody.contains("RF ARMED")) {
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}${normalizedPhone}_rf',
        true,
      );
      isArmedDisarmedMsg = true;
    } else if (upperBody.contains("RF DISARMED")) {
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}${normalizedPhone}_rf',
        false,
      );
      isArmedDisarmedMsg = true;
    }
    String finalBody = body;
    final String cleanStatus = AppUtils.cleanSystemStatusBody(body);

    final bool isFireGuardPanel = AppSingleton.isFireGuard ||
        (await SiteRepository().getByPhone(phone))
                ?.panelType
                .toLowerCase()
                .contains('fire guard') ==
            true;

    if (upperBody.contains("SYSTEM RESET") ||
        (isFireGuardPanel && upperBody.contains("RESET"))) {
      finalBody = 'Normal';
      await AppPreferences.setSystemStatus(normalizedPhone, 'Normal');
      await ControlStatusPrefs.instance.saveString('Normal');

      // Update DeviceStatus table preserving existing solar/battery/signal/silence/hooter
      try {
        final existing = await _statusRepo.getLatestByPhone(phone);
        final resetStatus = (existing != null)
            ? existing.copyWith(
                mainsPower: 'YES',
                systemStatus: 'Normal',
                fireSystem: 'Normal',
                wiredZone: 'NNNN',
                rfZone: 'NNNNNNNN',
                wiredStatus: 'Normal',
                rfStatus: 'Normal',
                wiredAlarm: '',
                rfAlarm: '',
                receivedAt: DateTime.now().toIso8601String(),
              )
            : DeviceStatus(
                userId: 1,
                phoneNo: phone,
                mainsPower: 'YES',
                solarPower: '',
                battery: '',
                signal: '',
                systemStatus: 'Normal',
                silenceStatus: '',
                hooterStatus: '',
                fireSystem: 'Normal',
                wiredZone: 'NNNN',
                rfZone: 'NNNNNNNN',
                wiredStatus: 'Normal',
                rfStatus: 'Normal',
                wiredAlarm: '',
                rfAlarm: '',
                extAlarm: '',
                receivedAt: DateTime.now().toIso8601String(),
              );
        await _statusRepo.insert(resetStatus);
        try {
          sl<DeviceStatusCubit>().loadAll(updatedPhone: phone, silent: true);
        } catch (_) {}
        debugPrint(
            '✅ Fire Guard System Reset DB status updated for $normalizedPhone (Preserved existing metrics)');
      } catch (e) {
        debugPrint('❌ Failed to insert reset status to DB: $e');
      }
    } else if (cleanStatus == 'ARMED') {
      newIsArmed = true;
      finalBody = 'ARMED';
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}$normalizedPhone',
        true,
      );
      await AppPreferences.put(
        '${PreferenceKeys.prePanicArmState}_$normalizedPhone',
        true,
      );
      isArmedDisarmedMsg = true;
    } else if (cleanStatus == 'DISARMED') {
      newIsArmed = false;
      finalBody = 'DISARMED';
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}$normalizedPhone',
        false,
      );
      await AppPreferences.put(
        '${PreferenceKeys.prePanicArmState}_$normalizedPhone',
        false,
      );
      isArmedDisarmedMsg = true;
    } else if (upperBody.contains("RESET")) {
      final dynamic targetStateVal = await AppPreferences.get(
        "${PreferenceKeys.armDisarmTargetState}_$normalizedPhone",
        null,
      );
      final bool? targetState = targetStateVal is bool ? targetStateVal : null;

      final bool isRetry = await AppPreferences.get(
        "${PreferenceKeys.armDisarmIsRetry}_$normalizedPhone",
        false,
      );

      // --- IGNORE RESET & KEEP LOADING CASES ---
      // Case 1: Currently ARMING (Target = true) -> Ignore RESET
      // Case 2: Currently DISARMING (Target = false) but FIRST ATTEMPT (Retry = false) -> Ignore RESET
      if (isPending &&
          (targetState == true || (targetState == false && !isRetry))) {
        debugPrint(
          "Ignoring RESET message for $normalizedPhone. Pending: $isPending, Target: $targetState, Retry: $isRetry. Loader will continue.",
        );
        return;
      }

      if (isPending && targetState == false && isRetry) {
        // Only treat RESET as DISARMED success if it's a RETRY attempt
        newIsArmed = false;
        finalBody = 'DISARMED';
        await AppPreferences.put(
          '${PreferenceKeys.isArmDisarm}$normalizedPhone',
          false,
        );
        await AppPreferences.put(
          '${PreferenceKeys.prePanicArmState}_$normalizedPhone',
          false,
        );
        isArmedDisarmedMsg = true;
        debugPrint(
          "RESET message received during RETRY DISARM. Setting state to DISARMED.",
        );
      } else {
        // Restoration logic for non-pending cases (e.g. status sync after Panic)
        final bool prePanicIsArmed = await AppPreferences.get(
          '${PreferenceKeys.prePanicArmState}_$normalizedPhone',
          await AppPreferences.get(
            '${PreferenceKeys.isArmDisarm}$normalizedPhone',
            false,
          ),
        );
        newIsArmed = prePanicIsArmed;
        finalBody = prePanicIsArmed ? 'ARMED' : 'DISARMED';
        await AppPreferences.put(
          '${PreferenceKeys.isArmDisarm}$normalizedPhone',
          prePanicIsArmed,
        );
        // If we were pending something else, we don't treat RESET as success
        isArmedDisarmedMsg = isPending ? false : true;
        debugPrint("RESET message received. Restored pre-panic state: $finalBody");
      }
      await AppPreferences.setSystemStatus(normalizedPhone, finalBody);
      await ControlStatusPrefs.instance.saveString(finalBody);
    }

    // 3. Save to database for reflection on Dashboard/List
    try {
      await _statusRepo.updateLatestStatus(
        phoneNo: phone,
        systemStatus: finalBody,
      );
      debugPrint('✅ System status saved to DB for $normalizedPhone: $finalBody');
      try {
        sl<DeviceStatusCubit>().loadAll(updatedPhone: phone, silent: true);
      } catch (_) {}
    } catch (e) {
      debugPrint('❌ Failed to save system status to DB: $e');
    }

    // 4. Handle failure/success tracking
    bool hasFailed = false;
    if (isPending) {
      hasFailed = !isArmedDisarmedMsg;
    }

    // NEW: If we got a valid status message (Armed/Disarmed) from a Health/Status update,
    // we should clear any previous "Failed" state even if we weren't strictly "Pending".
    if (isArmedDisarmedMsg) {
      hasFailed = false;
    }

    await AppPreferences.put(
      "${PreferenceKeys.armDisarmLastAttemptFailed}_$normalizedPhone",
      hasFailed,
    );
    await AppPreferences.put(
      "${PreferenceKeys.armDisarmPending}_$normalizedPhone",
      false,
    );

    debugPrint(
      "SMS Processed: $body -> $finalBody (Armed: $newIsArmed, Pending: false, Failed: $hasFailed)",
    );

    // 5. Force immediate UI refresh if cubit is available
    if (controlCubit != null) {
      await controlCubit.loadStatus(
        phoneNo: phone,
        manualIsArmed: newIsArmed,
        manualIsPending: false,
        // Direct override to stop loader and clear failed state
        manualHasFailed: hasFailed,
        body: finalBody,
      );
    }
  }
}
