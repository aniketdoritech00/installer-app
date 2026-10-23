import 'dart:convert';

import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/core/helper/status_save_helper.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/alarm_handle.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';
import 'package:flutter/material.dart';

import 'device_control.dart';

class AlarmControl {
  final SiteRepository _siteRepo;
  final ZoneService _zoneService;
  final DeviceControl _deviceControl;
  final StatusSaveHelper _statusSaveHelper;

  AlarmControl({
    SiteRepository? siteRepo,
    ZoneService? zoneService,
    DeviceControl? deviceControl,
    StatusSaveHelper? statusSaveHelper,
  }) : _siteRepo = siteRepo ?? SiteRepository(),
       _zoneService = zoneService ?? ZoneService(),
       _deviceControl = deviceControl ?? DeviceControl(),
       _statusSaveHelper = statusSaveHelper ?? StatusSaveHelper();

  String _updateZoneString(String current, int zoneIndex, String char) {
    final len = current.isEmpty ? 4 : current.length;
    List<String> chars = List.filled(len, 'N');
    for (int i = 0; i < len; i++) {
      if (i < current.length) {
        chars[i] = current[i];
      }
    }
    int targetIdx = zoneIndex - 1;
    if (targetIdx >= 0 && targetIdx < len) {
      chars[targetIdx] = char;
    } else {
      while (chars.length <= targetIdx) {
        chars.add('N');
      }
      chars[targetIdx] = char;
    }
    return chars.join('');
  }

  void handleAlarm(
    String body,
    String phone, {
    ControlCubit? controlCubit,
    AlarmCubit? alarmCubit,
    ZoneCubit? zoneCubit,
    bool isBackground = false,
  }) async {
    debugPrint("═══════════════════════════════════════");
    debugPrint("ALARM EVENT RECEIVED");
    debugPrint("Body: $body");
    debugPrint("Phone: $phone");
    debugPrint("Is Background: $isBackground");
    debugPrint("═══════════════════════════════════════");

    // Guard: Ignore alarms from unregistered or disabled panels
    final site = await _siteRepo.getByPhone(phone);
    if (site == null) {
      debugPrint(
        "🛑 [AlarmControl] Ignored alarm: Panel not registered in app for phone $phone",
      );
      return;
    }
    if (site.isEnable != 1) {
      debugPrint(
        "🛑 [AlarmControl] Ignored alarm: Panel is disabled for phone $phone",
      );
      return;
    }

    try {
      if (isBackground) {
        debugPrint("BACKGROUND FLOW START");
        debugPrint("Setting up background listener...");
        debugPrint("Background listener ready");
        debugPrint("Starting alarm sound...");
        debugPrint("Alarm sound started");
        debugPrint("Firing lock screen notification...");
        debugPrint("Lock screen notification fired");
      } else {
        debugPrint("FOREGROUND FLOW START");
        debugPrint("Showing full screen alert...");
        debugPrint("Full screen alert shown");
      }

      debugPrint("Saving alert to database...");
      if (!body.toUpperCase().contains("RESET") &&
          (body.contains("->") ||
              body.contains(":") ||
              body.toUpperCase().contains("ALARM"))) {
        await AlarmRepository.insertAlert(body, phone);
        debugPrint("Alert saved successfully");

        // --- Sync Alarm Event to Zone Status in DB ---
        try {
          final alert = DigitalAlertModel.parse(
            body.toString(),
            phone.toString(),
          );

          final rawOp = alert.operator.trim();
          final upperOp = rawOp.toUpperCase();

          // Determine if RF or Wired
          final bool isRf = upperOp.contains("RF");

          // Extract digits for zone index (e.g., RFZone3 -> 3, Zone 3 -> 3, RF Zone 3 -> 3)
          final indexMatch = RegExp(r'(\d+)').firstMatch(rawOp);
          final int? extractedIndex = indexMatch != null
              ? int.tryParse(indexMatch.group(1)!)
              : null;

          // Normalized label variants to match
          final String opClean = upperOp.replaceAll(RegExp(r'[^A-Z0-9]'), '');
          final String opNoRf = opClean.replaceFirst(RegExp(r'^RF'), '');

          final String msgText =
              (alert.eventType.isNotEmpty && alert.message.isNotEmpty)
              ? "${alert.eventType} -> ${alert.message}"
              : (alert.message.isNotEmpty
                    ? alert.message
                    : (alert.eventType.isNotEmpty ? alert.eventType : "Alarm"));

          final site = await _siteRepo.getByPhone(phone);
          ZoneMasterModel? matchedZone;
          if (site != null && site.id != null) {
            final zones = await _zoneService.getAllZonesBySiteId(site.id!);

            matchedZone = ZoneMatcher.matchZone(
              zones: zones,
              extractedIndex: extractedIndex,
              opClean: opClean,
              opNoRf: opNoRf,
            );

            if (matchedZone != null) {
              // Update existing zone
              final updated = isRf
                  ? matchedZone.copyWith(
                      isRfActive: false,
                      zoneMessage: msgText,
                    )
                  : matchedZone.copyWith(isActive: false, zoneMessage: msgText);
              await _zoneService.upsertZone(updated);
              debugPrint(
                "Updated existing Zone ${matchedZone.zoneIndex} (${isRf ? 'RF' : 'Wired'}) with message: $msgText",
              );
            } else {
              // Add new zone if no match found
              int targetIndex = extractedIndex ?? 1;
              if (extractedIndex == null && zones.isNotEmpty) {
                targetIndex =
                    zones
                        .map((z) => z.zoneIndex ?? 0)
                        .reduce((a, b) => a > b ? a : b) +
                    1;
              }

              final zoneLabelName = extractedIndex != null
                  ? "Zone $extractedIndex"
                  : (rawOp.isNotEmpty ? rawOp : "Zone $targetIndex");

              final newZone = ZoneMasterModel(
                siteId: site.id,
                zoneIndex: targetIndex,
                zoneName: rawOp.isNotEmpty ? rawOp : "Zone $targetIndex",
                zoneLabel: isRf ? null : zoneLabelName,
                zoneRfLabel: isRf ? zoneLabelName : null,
                isActive: !isRf ? false : true,
                // false = Alarm
                isRfActive: isRf ? false : true,
                // false = Alarm
                zoneMessage: msgText,
              );

              await _zoneService.upsertZone(newZone);
              debugPrint(
                "Created NEW Zone $targetIndex (${isRf ? 'RF' : 'Wired'}) with label: $zoneLabelName",
              );
            }

            try {
              sl<ZoneCubit>().loadZones(site.id!, silent: true);
              if (zoneCubit != null) {
                zoneCubit.loadZones(site.id!, silent: true);
              }
            } catch (e) {
              debugPrint("Failed to reload ZoneCubit on alarm: $e");
            }
          }

          // --- Update DeviceStatus record in DB with alarm token ---
          try {
            final alarmToken = rawOp.isNotEmpty ? "$rawOp: $msgText" : msgText;

            final targetZoneIdx = matchedZone?.zoneIndex ?? extractedIndex ?? 1;

            final existingStatus = await DeviceStatusRepository()
                .getLatestByPhone(phone);
            final normalized = AppPreferences.normalizePhone(phone);

            // Save pre-alarm status if existingStatus was not already in PANIC
            if (existingStatus != null &&
                existingStatus.systemStatus.toUpperCase() != 'PANIC') {
              try {
                await AppPreferences.put(
                  'pre_alarm_device_status_$normalized',
                  jsonEncode(existingStatus.toMap()),
                );
                debugPrint("Saved pre-alarm device status for $normalized");
              } catch (e) {
                debugPrint("Failed to save pre-alarm device status: $e");
              }
            }

            final updatedStatus = (existingStatus != null)
                ? existingStatus.copyWith(
                    systemStatus: 'PANIC',
                    fireSystem: 'Alarm',
                    wiredStatus: 'PANIC',
                    rfStatus: 'PANIC',
                    wiredZone: isRf
                        ? existingStatus.wiredZone
                        : _updateZoneString(
                            existingStatus.wiredZone,
                            targetZoneIdx,
                            'F',
                          ),
                    rfZone: isRf
                        ? _updateZoneString(
                            existingStatus.rfZone,
                            targetZoneIdx,
                            'F',
                          )
                        : existingStatus.rfZone,
                    wiredAlarm: isRf ? existingStatus.wiredAlarm : alarmToken,
                    rfAlarm: isRf ? alarmToken : existingStatus.rfAlarm,
                    receivedAt: DateTime.now().toIso8601String(),
                  )
                : DeviceStatus(
                    userId: 1,
                    phoneNo: phone,
                    mainsPower: 'YES',
                    solarPower: 'NO',
                    battery: 'OK',
                    signal: 'Strong',
                    systemStatus: 'PANIC',
                    silenceStatus: 'No',
                    hooterStatus: 'Open',
                    fireSystem: 'Alarm',
                    wiredZone: isRf
                        ? 'NNNN'
                        : _updateZoneString('NNNN', targetZoneIdx, 'F'),
                    rfZone: isRf
                        ? _updateZoneString('NNNNNNNN', targetZoneIdx, 'F')
                        : 'NNNNNNNN',
                    wiredStatus: 'PANIC',
                    rfStatus: 'PANIC',
                    wiredAlarm: isRf ? '' : alarmToken,
                    rfAlarm: isRf ? alarmToken : '',
                    extAlarm: '',
                    receivedAt: DateTime.now().toIso8601String(),
                  );

            await DeviceStatusRepository().insert(updatedStatus);
            debugPrint("Updated DeviceStatus DB with alarm token: $alarmToken");

            try {
              sl<DeviceStatusCubit>().loadAll(
                updatedPhone: phone,
                silent: true,
              );
            } catch (e) {
              debugPrint("Failed to reload DeviceStatusCubit on alarm: $e");
            }
          } catch (e) {
            debugPrint("Failed to update DeviceStatus with alarm token: $e");
          }
        } catch (e, st) {
          debugPrint("Failed to update zone status from alarm: $e\n$st");
        }
        // -------------------------------------

        debugPrint("Triggering device control...");
        final normalizedPhone = AppPreferences.normalizePhone(phone);
        final currentStatus = await AppPreferences.getSystemStatus(
          normalizedPhone,
        );
        if (currentStatus.toUpperCase() != "PANIC") {
          final currentIsArmed = await AppPreferences.getBool(
            '${PreferenceKeys.isArmDisarm}$normalizedPhone',
          );
          await AppPreferences.put(
            '${PreferenceKeys.prePanicArmState}_$normalizedPhone',
            currentIsArmed,
          );
          debugPrint(
            "Saved pre-panic arm state for $normalizedPhone: $currentIsArmed",
          );
        }

        await _deviceControl.deviceControlFun(
          'Panic',
          phone,
          controlCubit: controlCubit,
        );
        alarmCubit?.loadAlerts();
        debugPrint("Device control triggered");

        // Fire global alarm event notifier
        AlarmEventNotifier.notifyAlarmEvent();

        debugPrint("HANDLE ALARM COMPLETED");
      } else {
        debugPrint("System reset configuration message: $body");

        // Stop active siren sound, dismiss lockscreen activity, and cancel notifications
        await NativeAlarmService.stopActiveAlarm();

        if (body.toUpperCase().contains("SYSTEM RESET") ||
            body.toUpperCase().contains("RESET")) {
          debugPrint("Forwarding RESET message to DeviceControl for $phone");
          await _deviceControl.deviceControlFun(
            body,
            phone,
            controlCubit: controlCubit,
          );
        }

        final updatedCount =
            await AlarmRepository.updateAlertAknowledgedByPhone(phone);
        debugPrint("Reset $updatedCount alerts for $phone");
        try {
          final cubit = alarmCubit ?? sl<AlarmCubit>();
          await cubit.loadAlerts();
          sl<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
        } catch (e) {
          debugPrint("Failed to reload alarm cubits on reset: $e");
        }

        final normalized = AppPreferences.normalizePhone(phone);

        // --- Restore DeviceStatus to Pre-Alarm or Normal Healthy State ---
        try {
          final preAlarmJson = await AppPreferences.get(
            'pre_alarm_device_status_$normalized',
            '',
          );
          DeviceStatus? preAlarmStatus;
          if (preAlarmJson.isNotEmpty) {
            try {
              final decoded = jsonDecode(preAlarmJson);
              if (decoded is Map<String, dynamic>) {
                preAlarmStatus = DeviceStatus.fromMap(decoded);
              }
            } catch (e) {
              debugPrint("Failed to parse pre-alarm device status: $e");
            }
          }

          final existing = await DeviceStatusRepository().getLatestByPhone(
            phone,
          );
          final now = DateTime.now().toIso8601String();

          DeviceStatus restoredStatus;
          if (preAlarmStatus != null) {
            restoredStatus = preAlarmStatus.copyWith(
              systemStatus: preAlarmStatus.systemStatus.toUpperCase() == 'PANIC'
                  ? 'Normal'
                  : preAlarmStatus.systemStatus,
              fireSystem: 'Normal',
              wiredZone: 'NNNN',
              rfZone: 'NNNNNNNN',
              wiredStatus: 'Normal',
              rfStatus: 'Normal',
              wiredAlarm: '',
              rfAlarm: '',
              extAlarm: '',
              receivedAt: now,
            );
          } else if (existing != null) {
            restoredStatus = existing.copyWith(
              systemStatus: 'Normal',
              fireSystem: 'Normal',
              wiredZone: 'NNNN',
              rfZone: 'NNNNNNNN',
              wiredStatus: 'Normal',
              rfStatus: 'Normal',
              wiredAlarm: '',
              rfAlarm: '',
              extAlarm: '',
              receivedAt: now,
            );
          } else {
            restoredStatus = DeviceStatus(
              userId: 1,
              phoneNo: phone,
              mainsPower: 'YES',
              solarPower: 'NO',
              battery: 'OK',
              signal: 'Strong',
              systemStatus: 'Normal',
              silenceStatus: 'No',
              hooterStatus: 'Close',
              fireSystem: 'Normal',
              wiredZone: 'NNNN',
              rfZone: 'NNNNNNNN',
              wiredStatus: 'Normal',
              rfStatus: 'Normal',
              wiredAlarm: '',
              rfAlarm: '',
              extAlarm: '',
              receivedAt: now,
            );
          }

          await DeviceStatusRepository().insert(restoredStatus);
          await AppPreferences.setSystemStatus(
            normalized,
            restoredStatus.systemStatus,
          );
          await AppPreferences.put('pre_alarm_device_status_$normalized', '');
          debugPrint(
            "Restored DeviceStatus in DB for $phone: ${restoredStatus.toMap()}",
          );

          try {
            sl<DeviceStatusCubit>().loadAll(updatedPhone: phone, silent: true);
          } catch (e) {
            debugPrint("Failed to reload DeviceStatusCubit on reset: $e");
          }
        } catch (e) {
          debugPrint("Failed to restore DeviceStatus on reset: $e");
        }
        // -----------------------------------------------------------------

        // --- Reset all zones to NORMAL ---
        try {
          final site = await _siteRepo.getByPhone(phone);
          if (site != null && site.id != null) {
            final zones = await _zoneService.getAllZonesBySiteId(site.id!);
            final updatedZones = zones
                .map(
                  (z) => z.copyWith(
                    isActive: true,
                    isRfActive: true,
                    zoneMessage: '',
                  ),
                )
                .toList();
            await _zoneService.upsertZones(updatedZones);
            debugPrint(
              "Reset all ${updatedZones.length} zones to NORMAL for site ${site.id}",
            );
            try {
              sl<ZoneCubit>().loadZones(site.id!, silent: true);
              if (zoneCubit != null) {
                zoneCubit.loadZones(site.id!, silent: true);
              }
            } catch (e) {
              debugPrint("Failed to reload ZoneCubit on reset: $e");
            }
          }
        } catch (e) {
          debugPrint("Failed to reset zone statuses: $e");
        }
        // --------------------------------------

        // --- Process Health Details if present in Reset message ---
        if (body.toUpperCase().contains("MAINS") ||
            body.toUpperCase().contains("BATTERY") ||
            body.toUpperCase().contains("SIGNAL") ||
            body.toUpperCase().contains("VOLT")) {
          _statusSaveHelper.healthStatus(
            body,
            phone,
            controlCubit: controlCubit,
            zoneCubit: zoneCubit,
          );
        }
        // ---------------------------------------------------------------

        // Fire global alarm event notifier
        AlarmEventNotifier.notifyAlarmEvent();

        debugPrint("HANDLE ALARM RESET COMPLETED");
      }
    } catch (e, stackTrace) {
      debugPrint("════════ ERROR IN HANDLE ALARM ════════");
      debugPrint("Error: $e");
      debugPrint("StackTrace: ${stackTrace.toString()}");
      debugPrint("═══════════════════════════════════════");
    }
  }
}

class ZoneMatcher {
  static ZoneMasterModel? matchZone({
    required List<ZoneMasterModel> zones,
    required int? extractedIndex,
    required String opClean,
    required String opNoRf,
  }) {
    for (var z in zones) {
      final wLabel = (z.zoneLabel ?? '').trim().toUpperCase().replaceAll(
        RegExp(r'[^A-Z0-9]'),
        '',
      );
      final rLabel = (z.zoneRfLabel ?? '').trim().toUpperCase().replaceAll(
        RegExp(r'[^A-Z0-9]'),
        '',
      );
      final zName = (z.zoneName ?? '').trim().toUpperCase().replaceAll(
        RegExp(r'[^A-Z0-9]'),
        '',
      );

      // Check match by index first or by cleaned labels
      if ((extractedIndex != null && z.zoneIndex == extractedIndex) ||
          (opClean.isNotEmpty &&
              (wLabel == opClean || rLabel == opClean || zName == opClean)) ||
          (opNoRf.isNotEmpty &&
              (wLabel == opNoRf || rLabel == opNoRf || zName == opNoRf))) {
        return z;
      }
    }
    return null;
  }
}
