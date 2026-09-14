import 'package:di_cqur/shared_preference/control_status_prefs.dart';
import 'package:di_cqur/repository/device_status_log.dart' as repo;
import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';

class DeviceControl {
  void deviceControlFun(
    String body,
    String phone, {
    ControlCubit? controlCubit,
  }) async {
    final normalizedPhone = AppPreferences.normalizePhone(phone);

    // 1. Save to both preference systems for maximum compatibility
    await AppPreferences.setSystemStatus(normalizedPhone, body);
    await ControlStatusPrefs.instance.saveString(body);

    final bool isPending = await AppPreferences.get(
      "${PreferenceKeys.armDisarmPending}_$normalizedPhone",
      false,
    );

    // 2. Detect the new state
    final upperBody = body.toUpperCase();
    bool isArmedDisarmedMsg = false;
    bool? newIsArmed;

    // Detect Wired/RF specifically if possible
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
    if (upperBody.contains("DISARMED") &&
        !upperBody.contains("WIRED") &&
        !upperBody.contains("RF")) {
      newIsArmed = false;
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}$normalizedPhone',
        false,
      );
      await AppPreferences.put(
        '${PreferenceKeys.prePanicArmState}_$normalizedPhone',
        false,
      );
      isArmedDisarmedMsg = true;
    } else if (upperBody.contains("ARMED") &&
        !upperBody.contains("WIRED") &&
        !upperBody.contains("RF")) {
      newIsArmed = true;
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}$normalizedPhone',
        true,
      );
      await AppPreferences.put(
        '${PreferenceKeys.prePanicArmState}_$normalizedPhone',
        true,
      );
      isArmedDisarmedMsg = true;
    } else if (upperBody.contains("RESET")) {
      final bool prePanicIsArmed = await AppPreferences.get(
        '${PreferenceKeys.prePanicArmState}_$normalizedPhone',
        await AppPreferences.get('${PreferenceKeys.isArmDisarm}$normalizedPhone', false),
      );
      newIsArmed = prePanicIsArmed;
      finalBody = prePanicIsArmed ? 'ARMED' : 'DISARMED';
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}$normalizedPhone',
        prePanicIsArmed,
      );
      await AppPreferences.setSystemStatus(normalizedPhone, finalBody);
      await ControlStatusPrefs.instance.saveString(finalBody);
      isArmedDisarmedMsg = true;
    }

    // 3. Save to database for reflection on Dashboard/List
    try {
      final repo.DeviceStatusRepository statusRepo = repo.DeviceStatusRepository();
      await statusRepo.updateLatestStatus(
        phoneNo: phone,
        systemStatus: body,
      );
      print("✅ System status saved to DB for $normalizedPhone");
    } catch (e) {
      print("❌ Failed to save system status to DB: $e");
    }

    // 4. Handle failure/success tracking
    bool hasFailed = false;
    if (isPending) {
      hasFailed = !isArmedDisarmedMsg;
      await AppPreferences.put(
        "${PreferenceKeys.armDisarmLastAttemptFailed}_$normalizedPhone",
        hasFailed,
      );
      await AppPreferences.put(
        "${PreferenceKeys.armDisarmPending}_$normalizedPhone",
        false,
      );
    }

    print(
      "SMS Processed: $body (Armed: $newIsArmed, Pending: false, Failed: $hasFailed)",
    );

    // 5. Force immediate UI refresh if cubit is available
    if (controlCubit != null) {
      await controlCubit.loadStatus(
        phoneNo: phone,
        manualIsArmed: newIsArmed,
        manualIsPending: false,
        // Direct override to stop loader
        manualHasFailed: isPending ? hasFailed : null,
        body: body,
      );
    }
  }
}
