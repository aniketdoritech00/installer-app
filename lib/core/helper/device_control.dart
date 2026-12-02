import 'package:di_cqur/core/preferences/control_status_pref.dart';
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
    await ControlStatusPref.instance.saveString(body);
    final bool isPending = await AppPreferences.get(
      "${PreferenceKeys.armDisarmPending}_$normalizedPhone",
      false,
    );
    final upperBody = body.toUpperCase();
    bool isArmedDisarmedMsg = false;
    bool? newIsArmed;
    final wiredState = RegExp(
      r'\bWIRED(?:\s+SYSTEM)?(?:\s+STATUS)?\s*[:\-]?\s*(?:IS\s+)?(ARMED|DISARMED)\b',
    ).firstMatch(upperBody)?.group(1);
    final rfState = RegExp(
      r'\bRF(?:\s+SYSTEM)?(?:\s+STATUS)?\s*[:\-]?\s*(?:IS\s+)?(ARMED|DISARMED)\b',
    ).firstMatch(upperBody)?.group(1);
    final String? wiredStatusUpdate = wiredState;
    final String? rfStatusUpdate = rfState;

    if (wiredState != null) {
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}${normalizedPhone}_wired',
        wiredState == 'ARMED',
      );
      isArmedDisarmedMsg = true;
    }
    if (rfState != null) {
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}${normalizedPhone}_rf',
        rfState == 'ARMED',
      );
      isArmedDisarmedMsg = true;
    }
    String finalBody = body;
    final String cleanStatus = AppUtils.cleanSystemStatusBody(body);

    final bool isFireGuardPanel =
        AppSingleton.isFireGuard ||
        (await SiteRepository().getByPhone(
              phone,
            ))?.panelType.toLowerCase().contains('fire guard') ==
            true;
    final dynamic targetStateVal = await AppPreferences.get(
      "${PreferenceKeys.armDisarmTargetState}_$normalizedPhone",
      null,
    );
    final bool? targetState = targetStateVal is bool ? targetStateVal : null;
    final bool isRetry = await AppPreferences.get(
      "${PreferenceKeys.armDisarmIsRetry}_$normalizedPhone",
      false,
    );
    final bool isPendingDisarmResetResponse =
        isPending && targetState == false;
    final bool isSystemResetResponse = RegExp(
      r'\bSYSTEM\s+(?:RESET|REST)\b',
    ).hasMatch(upperBody);
    final bool isPanelReset =
        !isPendingDisarmResetResponse &&
        ((isFireGuardPanel &&
                (isSystemResetResponse || upperBody.contains("RESET"))) ||
            isSystemResetResponse);

    if (isPanelReset) {
      final previousArmStatus = AppUtils.cleanSystemStatusBody(
        await AppPreferences.getSystemStatus(normalizedPhone),
      );
      final hasKnownArmStatus =
          await AppPreferences.get(
            'arm_disarm_status_known_$normalizedPhone',
            false,
          ) ||
          previousArmStatus == 'ARMED' ||
          previousArmStatus == 'DISARMED';
      final savedArmed = await AppPreferences.get(
        '${PreferenceKeys.isArmDisarm}$normalizedPhone',
        false,
      );
      finalBody = hasKnownArmStatus
          ? (previousArmStatus == 'ARMED' ||
                    (previousArmStatus != 'DISARMED' && savedArmed)
                ? 'ARMED'
                : 'DISARMED')
          : 'UNKNOWN';
      await AppPreferences.setSystemStatus(normalizedPhone, finalBody);
      await ControlStatusPref.instance.saveString(finalBody);

      try {
        final existing = await _statusRepo.getLatestByPhone(phone);
        final now = DateTime.now().toIso8601String();
        final resetStatus = (existing != null)
            ? existing.copyWith(
                hooterStatus: 'Normal',
                hooterStatusReportedAt: now,
                receivedAt: now,
              )
            : DeviceStatus.empty().copyWith(
                userId: 1,
                phoneNo: phone,
                hooterStatus: 'Normal',
                hooterStatusReportedAt: now,
                receivedAt: now,
              );
        await _statusRepo.insert(resetStatus);
        try {
          sl<DeviceStatusCubit>().loadAll(updatedPhone: phone, silent: true);
        } catch (_) {}
        debugPrint(
          '✅ Fire Guard System Reset DB status updated for $normalizedPhone (Preserved existing metrics)',
        );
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
    } else if (upperBody.contains("RESET") || isSystemResetResponse) {
      // RESET confirms a pending disarm because the panel is already disarmed.
      // While arming, keep waiting for an explicit armed response.
      if (isPending && targetState == true) {
        debugPrint(
          "Ignoring RESET message for $normalizedPhone. Pending: $isPending, Target: $targetState, Retry: $isRetry. Loader will continue.",
        );
        return;
      }

      if (isPending && targetState == false) {
        // Treat RESET as DISARMED success for any pending disarm attempt.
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
        final savedArmStatus = AppUtils.cleanSystemStatusBody(
          await AppPreferences.getSystemStatus(normalizedPhone),
        );
        final hasKnownArmStatus =
            await AppPreferences.get(
              'arm_disarm_status_known_$normalizedPhone',
              false,
            ) ||
            savedArmStatus == 'ARMED' ||
            savedArmStatus == 'DISARMED';

        if (hasKnownArmStatus) {
          final bool prePanicIsArmed = savedArmStatus == 'ARMED'
              ? true
              : savedArmStatus == 'DISARMED'
              ? false
              : await AppPreferences.get(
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
          isArmedDisarmedMsg = !isPending;
        } else {
          newIsArmed = null;
          finalBody = 'UNKNOWN';
          isArmedDisarmedMsg = false;
        }
        debugPrint('RESET message received. Restored state: $finalBody');
      }
      if (newIsArmed != null) {
        await AppPreferences.setSystemStatus(normalizedPhone, finalBody);
        await ControlStatusPref.instance.saveString(finalBody);
      }
    }

    if (newIsArmed != null) {
      await AppPreferences.put(
        'arm_disarm_status_known_$normalizedPhone',
        true,
      );
    }

    // 3. Save to database for reflection on Dashboard/List
    if (!isPanelReset) {
      try {
        await _statusRepo.updateLatestStatus(
          phoneNo: phone,
          systemStatus: finalBody,
          wiredStatus: wiredStatusUpdate,
          rfStatus: rfStatusUpdate,
        );
        debugPrint(
          '✅ System status saved to DB for $normalizedPhone: $finalBody',
        );
        try {
          sl<DeviceStatusCubit>().loadAll(updatedPhone: phone, silent: true);
        } catch (_) {}
      } catch (e) {
        debugPrint('❌ Failed to save system status to DB: $e');
      }
    }
    bool hasFailed = false;
    if (isPending) {
      hasFailed = !isArmedDisarmedMsg;
    }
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

    if (controlCubit != null || (isPending && isArmedDisarmedMsg)) {
      final cubit = controlCubit ?? sl<ControlCubit>();
      await cubit.loadStatus(
        phoneNo: phone,
        manualIsArmed: newIsArmed,
        manualIsPending: false,
        manualHasFailed: hasFailed,
        body: finalBody,
      );
    }
  }
}
