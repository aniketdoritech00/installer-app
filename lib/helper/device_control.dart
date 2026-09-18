import 'package:di_cqur/shared_preference/control_status_prefs.dart';
import 'package:di_cqur/repository/device_status_log.dart' as repo;
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';

class DeviceControl {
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

    if (cleanStatus == 'ARMED') {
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
        print(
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
        print(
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
        print("RESET message received. Restored pre-panic state: $finalBody");
      }
      await AppPreferences.setSystemStatus(normalizedPhone, finalBody);
      await ControlStatusPrefs.instance.saveString(finalBody);
    }

    // 3. Save to database for reflection on Dashboard/List
    try {
      final repo.DeviceStatusRepository statusRepo =
          repo.DeviceStatusRepository();
      await statusRepo.updateLatestStatus(
        phoneNo: phone,
        systemStatus: finalBody,
      );
      print("✅ System status saved to DB for $normalizedPhone: $finalBody");
    } catch (e) {
      print("❌ Failed to save system status to DB: $e");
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

    print(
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
