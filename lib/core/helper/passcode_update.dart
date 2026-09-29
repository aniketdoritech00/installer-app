import 'package:di_cqur/core/preferences/passcode_prefs.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';

class PasscodeUpdate {
  Future<void> updatePasscode(String body, String phone) async {
    debugPrint("Calsed inside update Passcode changed by $phone");
    final sender = AppUtils.cleanPhoneNumber(phone);
    final String? passcode = await PasscodeService().getPasscode(sender);
    if (passcode != null) {
      debugPrint("Calsed inside update Passcode changed by $phone");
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
      debugPrint("Called inside updatePasscode by $phone");

      final sender = AppUtils.cleanPhoneNumber(phone);

      // 🔹 NEW: Try to get PENDING passcode first
      String? passcode = await AppPreferences.getPendingPasscode(sender);

      // Fallback to PasscodeService if not found (for legacy support)
      passcode ??= await PasscodeService().getPasscode(sender);

      if (passcode != null && passcode.isNotEmpty) {
        debugPrint("Passcode to update => $passcode");

        await SiteRepository().updatePanelPinBySim(sender, passcode);
        await PasscodeService().savePasscode(sender, passcode);

        // Clear pending after successful update
        await AppPreferences.setPendingPasscode(sender, "");

        debugPrint("Panel pin updated successfully for $sender");
      } else {
        debugPrint("No pending passcode found for $sender");
      }

      await _handleSyncSuccess(phone, ConfigType.passcode, syncTimeCubit);
    } catch (e, stackTrace) {
      debugPrint("updatePasscode Error => $e");
      debugPrint(stackTrace.toString());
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
      await AppPreferences.setSyncResult(key, "SUCCESS");
    }
  }

  Future<void> updateZoneLabel(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
    ZoneCubit? zoneCubit,
  }) async {
    try {
      debugPrint("Called inside updateZoneLabel by $phone with body:\n$body");

      // 1. Resolve site
      final site = await SiteRepository().getSiteByPhone(phone);
      if (site == null) {
        debugPrint("Site not found for phone $phone");
        return;
      }

      final Map<int, String> wiredIndexMap = {};
      final Map<int, String> rfIndexMap = {};

      final lines = body.split(RegExp(r'[\r\n]+'));

      for (var rawLine in lines) {
        final line = rawLine.trim();
        if (line.isEmpty) continue;
        final upperLine = line.toUpperCase();

        if (upperLine.contains("WIRED:") || upperLine.contains("RF:")) {
          String currentWired = "";
          String currentRf = "";

          final wiredIdx = upperLine.indexOf("WIRED:");
          final rfIdx = upperLine.indexOf("RF:");

          if (wiredIdx != -1 && rfIdx != -1) {
            if (wiredIdx < rfIdx) {
              currentWired = line.substring(wiredIdx + 6, rfIdx).trim();
              currentRf = line.substring(rfIdx + 3).trim();
            } else {
              currentRf = line.substring(rfIdx + 3, wiredIdx).trim();
              currentWired = line.substring(wiredIdx + 6).trim();
            }
          } else if (wiredIdx != -1) {
            currentWired = line.substring(wiredIdx + 6).trim();
          } else if (rfIdx != -1) {
            currentRf = line.substring(rfIdx + 3).trim();
          }

          if (currentWired.isNotEmpty) {
            final parts = currentWired.split(',');
            int idx = 1;
            for (final p in parts) {
              final val = p.trim();
              if (val.isNotEmpty) {
                wiredIndexMap[idx] = val;
                idx++;
              }
            }
          }

          if (currentRf.isNotEmpty) {
            final parts = currentRf.split(',');
            int idx = 1;
            for (final p in parts) {
              final val = p.trim();
              if (val.isNotEmpty) {
                rfIndexMap[idx] = val;
                idx++;
              }
            }
          }
        } else if (upperLine.startsWith("ZONE LABEL:") ||
            upperLine.startsWith("RF ZONE LABEL:") ||
            upperLine.startsWith("LABEL:")) {
          final isRf = upperLine.startsWith("RF ZONE LABEL:");
          String content = line;
          if (upperLine.startsWith("RF ZONE LABEL:")) {
            content = line.substring("RF ZONE LABEL:".length).trim();
          } else if (upperLine.startsWith("ZONE LABEL:")) {
            content = line.substring("ZONE LABEL:".length).trim();
          } else if (upperLine.startsWith("LABEL:")) {
            content = line.substring("LABEL:".length).trim();
          }

          if (content.isNotEmpty) {
            final items = content.split(",");
            int autoIdx = 1;
            for (final item in items) {
              final trimmed = item.trim();
              if (trimmed.isEmpty) continue;

              if (trimmed.contains(":")) {
                final parts = trimmed.split(":");
                final idxStr = parts[0].trim();
                final labelStr = parts.sublist(1).join(":").trim();
                final parsedIdx = int.tryParse(idxStr);
                if (parsedIdx != null) {
                  if (isRf) {
                    rfIndexMap[parsedIdx] = labelStr;
                  } else {
                    wiredIndexMap[parsedIdx] = labelStr;
                  }
                  continue;
                }
              }

              if (isRf) {
                rfIndexMap[autoIdx] = trimmed;
              } else {
                wiredIndexMap[autoIdx] = trimmed;
              }
              autoIdx++;
            }
          }
        }
      }

      if (wiredIndexMap.isEmpty && rfIndexMap.isEmpty) {
        debugPrint("No zone labels parsed from: $body");
        return;
      }

      final existingZones = await ZoneService().getZonesBySiteId(site.id!);
      final Map<int, ZoneMasterModel> existingMap = {
        for (final z in existingZones)
          if (z.zoneIndex != null) z.zoneIndex!: z,
      };

      final allIndices = <int>{
        ...existingMap.keys,
        ...wiredIndexMap.keys,
        ...rfIndexMap.keys,
      }.toList()..sort();

      final List<ZoneMasterModel> zonesToUpdate = [];

      for (final zoneIndex in allIndices) {
        final existing = existingMap[zoneIndex];
        final wiredLabel = wiredIndexMap[zoneIndex] ?? existing?.zoneLabel;
        final rfLabel = rfIndexMap[zoneIndex] ?? existing?.zoneRfLabel;

        final displayName = (wiredLabel != null && wiredLabel.isNotEmpty)
            ? wiredLabel
            : (existing?.zoneName ?? "Zone $zoneIndex");

        if (existing == null) {
          zonesToUpdate.add(
            ZoneMasterModel(
              siteId: site.id!,
              zoneName: displayName,
              zoneIndex: zoneIndex,
              zoneLabel: wiredLabel ?? "",
              zoneRfLabel: rfLabel ?? "",
              zoneMessage: "",
              isActive: true,
              isRfActive: true,
            ),
          );
        } else {
          zonesToUpdate.add(
            existing.copyWith(
              zoneName: displayName,
              zoneLabel: wiredLabel ?? existing.zoneLabel,
              zoneRfLabel: rfLabel ?? existing.zoneRfLabel,
            ),
          );
        }
      }

      if (zonesToUpdate.isNotEmpty) {
        await ZoneService().upsertZones(zonesToUpdate);
        debugPrint(
          "Successfully upserted ${zonesToUpdate.length} zone labels for site ${site.id}",
        );

        if (site.id != null) {
          await SiteRepository().updateZoneCount(
            site.id!,
            zonesToUpdate.length.toString(),
          );
          await AppPreferences.put(
            "lastZoneSyncTime_${site.id}",
            DateTime.now().toIso8601String(),
          );
        }

        if (zoneCubit != null && site.id != null) {
          await zoneCubit.loadZones(site.id!);
        }

        await _handleSyncSuccess(phone, ConfigType.dialSettings, syncTimeCubit);
      }
    } catch (e, stackTrace) {
      debugPrint("updateZoneLabel Error => $e");
      debugPrint(stackTrace.toString());
    }
  }

  Future<void> updateZoneProperty(String body, String phone) async {
    try {
      debugPrint("Called inside updateZoneProperty by $phone");
    } catch (e) {
      debugPrint("updateZoneProperty Error => $e");
    }
  }

  Future<void> updateZoneMessage(String body, String phone) async {
    try {
      debugPrint("Called inside updateZoneMessage by $phone");
    } catch (e) {
      debugPrint("updateZoneMessage Error => $e");
    }
  }

  Future<void> updateRetryTime(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      debugPrint("Called inside updateRetryTime by $phone");
      await _handleSyncSuccess(phone, ConfigType.dialSettings, syncTimeCubit);
    } catch (e) {
      debugPrint("updateRetryTime Error => $e");
    }
  }

  Future<void> updateDateTime(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      debugPrint("Called inside updateDateTime by $phone: $body");
      await _handleSyncSuccess(phone, ConfigType.time, syncTimeCubit);
      await _handleSyncSuccess(phone, ConfigType.syncTime, syncTimeCubit);
    } catch (e) {
      debugPrint("updateDateTime Error => $e");
    }
  }

  Future<void> updateSilentMode(
    String body,
    String phone, {
    ControlCubit? controlCubit,
  }) async {
    try {
      debugPrint("Called inside updateSilentMode by $phone: $body");
      final normalized = AppPreferences.normalizePhone(phone);

      if (controlCubit != null) {
        await controlCubit.setSilentComplete(phone, true);
      } else {
        await AppPreferences.put(
          '${PreferenceKeys.silentModePending}_$normalized',
          false,
        );
        await AppPreferences.put(
          '${PreferenceKeys.silentModeLastAttemptFailed}_$normalized',
          false,
        );
      }
      debugPrint("✅ Silent mode state completed successfully for $phone");
    } catch (e) {
      debugPrint("updateSilentMode Error => $e");
    }
  }

  Future<void> updateDialSettings(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      debugPrint("Called inside updateDialSettings by $phone");
      await _handleSyncSuccess(phone, ConfigType.dialSettings, syncTimeCubit);
    } catch (e) {
      debugPrint("updateDialSettings Error => $e");
    }
  }

  Future<void> updateTimeSync(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      debugPrint("Called inside updateTimeSync by $phone: $body");
      await _handleSyncSuccess(phone, ConfigType.time, syncTimeCubit);
      await _handleSyncSuccess(phone, ConfigType.syncTime, syncTimeCubit);
    } catch (e) {
      debugPrint("updateTimeSync Error => $e");
    }
  }

  Future<void> updateAlarmTime(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      debugPrint("Called inside updateAlarmTime by $phone");
      await _handleSyncSuccess(phone, ConfigType.alarmTime, syncTimeCubit);
    } catch (e) {
      debugPrint("updateAlarmTime Error => $e");
    }
  }

  Future<void> updateDelayTime(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      debugPrint("Called inside updateDelayTime by $phone");
      await _handleSyncSuccess(phone, ConfigType.delay, syncTimeCubit);
    } catch (e) {
      debugPrint("updateDelayTime Error => $e");
    }
  }

  Future<void> updateProtectionMode(
    String body,
    String phone, {
    SyncTimeCubit? syncTimeCubit,
  }) async {
    try {
      debugPrint("Called inside updateProtectionMode by $phone");
      await _handleSyncSuccess(phone, ConfigType.protectionMode, syncTimeCubit);
    } catch (e) {
      debugPrint("updateProtectionMode Error => $e");
    }
  }
}
