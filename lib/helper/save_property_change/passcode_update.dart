import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:di_cqur/db/db_model/settings_model/zone_master_model.dart';
import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/repository/zone_label_repo.dart';
import 'package:di_cqur/shared_preference/passcode_prefs.dart';
import 'package:di_cqur/utils/app_utils.dart';

class PasscodeUpdate {
  Future<void> updatePasscode(String body, String phone) async {
    print("Calsed inside update Passcode changed by $phone");
    final sender = AppUtils.cleanPhoneNumber(phone);
    final String? passcode = await PasscodeService().getPasscode(sender);
    if (passcode != null) {
      print("Calsed inside update Passcode changed by $phone");
      SiteRepository().updatePanelPinBySim(sender, passcode);
    }
  }
}

class ConfigurationUpdate {
  Future<void> updatePasscode(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      print("Called inside updatePasscode by $phone");

      final sender = AppUtils.cleanPhoneNumber(phone);

      // 🔹 NEW: Try to get PENDING passcode first
      String? passcode = await AppPreferences.getPendingPasscode(sender);

      // Fallback to PasscodeService if not found (for legacy support)
      passcode ??= await PasscodeService().getPasscode(sender);

      if (passcode != null && passcode.isNotEmpty) {
        print("Passcode to update => $passcode");

        await SiteRepository().updatePanelPinBySim(sender, passcode);
        await PasscodeService().savePasscode(sender, passcode);

        // Clear pending after successful update
        await AppPreferences.setPendingPasscode(sender, "");

        print("Panel pin updated successfully for $sender");
      } else {
        print("No pending passcode found for $sender");
      }

      await _handleSyncSuccess(phone, ConfigType.passcode, syncTimeCubit);
    } catch (e, stackTrace) {
      print("updatePasscode Error => $e");
      print(stackTrace);
    }
  }

  Future<void> _handleSyncSuccess(
    String phone,
    ConfigType type,
    SyncTimeCubit? cubit,
  ) async {
    if (cubit != null) {
      cubit.syncSuccess(phone, type);
    } else {
      final normalized = AppPreferences.normalizePhone(phone);
      final key = '${normalized}_${type.name}';
      await AppPreferences.setSyncStartTime(key, "");
      await AppPreferences.setSyncResult(key, "SUCCESS");
      print("✅ Sync Success flagged in background for $key");
    }
  }

  Future<void> updateZoneLabel(
    String body,
    String phone, {
    ZoneCubit? zoneCubit,
  }) async {
    try {
      print("Updating zone labels for $phone");
      print("Body => $body");

      final sender = AppUtils.cleanPhoneNumber(phone);
      final site = await SiteRepository().getByPhone(sender);
      if (site == null || site.id == null) {
        print("Site not found for $sender");
        return;
      }

      final lines = body.split(RegExp(r'\r?\n'));
      final List<String> wiredLabels = [];
      final List<String> rfLabels = [];

      for (var line in lines) {
        final upperLine = line.toUpperCase().trim();
        if (upperLine.contains('WIRED:')) {
          final parts = line.split(':');
          if (parts.length > 1) {
            final labels = parts[1].split(',');
            for (var label in labels) {
              final trimmed = label.trim();
              if (trimmed.isNotEmpty) wiredLabels.add(trimmed);
            }
          }
        } else if (upperLine.contains('RF:')) {
          final parts = line.split(':');
          if (parts.length > 1) {
            final labels = parts[1].split(',');
            for (var label in labels) {
              var labelText = label.trim();
              if (labelText.isNotEmpty) {
                rfLabels.add(labelText);
              }
            }
          }
        }
      }

      print("Parsed Wired: $wiredLabels");
      print("Parsed RF: $rfLabels");

      if (wiredLabels.isNotEmpty || rfLabels.isNotEmpty) {
        final existingZones = await ZoneService().getAllZonesBySiteId(site.id!);
        final List<ZoneMasterModel> zonesToUpdate = [];

        final int maxIndex = [
          wiredLabels.length,
          rfLabels.length,
        ].reduce((a, b) => a > b ? a : b);

        print("Updating $maxIndex zones based on parsed labels");

        for (int i = 0; i < maxIndex; i++) {
          final zoneIndex = i + 1;
          final wiredLabel = i < wiredLabels.length ? wiredLabels[i] : null;
          final rfLabel = i < rfLabels.length ? rfLabels[i] : null;

          final existing = existingZones.firstWhere(
            (z) => z.zoneIndex == zoneIndex,
            orElse: () =>
                ZoneMasterModel(siteId: site.id, zoneIndex: zoneIndex),
          );

          zonesToUpdate.add(
            existing.copyWith(
              zoneLabel: wiredLabel ?? existing.zoneLabel,
              zoneRfLabel: rfLabel ?? existing.zoneRfLabel,
            ),
          );
        }

        await ZoneService().upsertZones(zonesToUpdate);
        print(
          "Successfully processed ${zonesToUpdate.length} zone labels for upsert",
        );

        // Update site's zone count in site_master table to match actual parsed zones
        if (zonesToUpdate.isNotEmpty) {
          await SiteRepository().updateZoneCount(
            site.id!,
            zonesToUpdate.length.toString(),
          );
        }

        if (site.id != null) {
          await AppPreferences.put(
            "lastZoneSyncTime_${site.id}",
            DateTime.now().toIso8601String(),
          );
        }

        if (zoneCubit != null) {
          await zoneCubit.loadZones(site.id!, isFromSms: true);
        }
      } else {
        print("No labels found to update in body");
      }
    } catch (e, st) {
      print("updateZoneLabel Error => $e");
      print(st);
    }
  }

  Future<void> updateZoneProperty(String body, String phone) async {
    try {
      print("Updating zone property for $phone");
      print("Body => $body");
    } catch (e) {
      print("updateZoneProperty Error => $e");
    }
  }

  Future<void> updateZoneMessage(String body, String phone) async {
    try {
      print("Updating zone message for $phone");
      print("Body => $body");
    } catch (e) {
      print("updateZoneMessage Error => $e");
    }
  }

  Future<void> updateRetryTime(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      print("Updating retry time for $phone");
      print("Body => $body");

      await _handleSyncSuccess(phone, ConfigType.dialSettings, syncTimeCubit);
    } catch (e) {
      print("updateRetryTime Error => $e");
    }
  }

  Future<void> updateDateTime(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      print("Updating date & time for $phone");
      print("Body => $body");

      await _handleSyncSuccess(phone, ConfigType.time, syncTimeCubit);
    } catch (e) {
      print("updateDateTime Error => $e");
    }
  }

  Future<void> updateSilentMode(
    String body,
    String phone, {
    ControlCubit? controlCubit,
  }) async {
    try {
      print("Updating silent mode for $phone");
      print("Body => $body");

      bool? isSilent;
      if (body.toUpperCase().contains("ON")) {
        isSilent = true;
      } else if (body.toUpperCase().contains("OFF")) {
        isSilent = false;
      }

      if (controlCubit != null) {
        await controlCubit.setSilentComplete(phone, true, isSilent: isSilent);
      } else {
        // Background sync to preferences
        final normalized = AppPreferences.normalizePhone(phone);
        await AppPreferences.put(
          "${PreferenceKeys.silentModePending}_$normalized",
          false,
        );
        if (isSilent != null) {
          await AppPreferences.put(
            '${PreferenceKeys.isSilentMode}$normalized',
            isSilent,
          );
        }
        print("✅ Silent mode updated in background for $normalized");
      }
    } catch (e) {
      print("updateSilentMode Error => $e");
    }
  }

  Future<void> updateAlarmTime(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      print("Updating alarm time for $phone");
      print("Body => $body");

      await _handleSyncSuccess(phone, ConfigType.alarmTime, syncTimeCubit);
    } catch (e) {
      print("updateAlarmTime Error => $e");
    }
  }

  Future<void> updateDelayTime(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      print("Updating delay time for $phone");
      print("Body => $body");

      await _handleSyncSuccess(phone, ConfigType.delay, syncTimeCubit);
    } catch (e) {
      print("updateDelayTime Error => $e");
    }
  }

  Future<void> updateProtectionMode(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      print("Updating protection mode for $phone");
      print("Body => $body");

      await _handleSyncSuccess(phone, ConfigType.protectionMode, syncTimeCubit);
    } catch (e) {
      print("updateProtectionMode Error => $e");
    }
  }
}
