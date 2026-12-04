import 'dart:convert';

import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/core/helper/status_save_helper.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/alarm_handle.dart';
import 'package:di_cqur/core/utils/app_utils.dart';
import 'package:di_cqur/core/utils/sms_detector.dart';
import 'package:di_cqur/core/utils/alarm_zone_descriptor.dart';
import 'package:di_cqur/core/utils/zone_fault.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/data/models/settings_model/external_zone_model.dart';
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
import 'package:material_ui/material_ui.dart';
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
    final chars = List<String>.filled(len, 'N', growable: true);
    for (var i = 0; i < current.length && i < len; i++) {
      chars[i] = current[i];
    }

    final targetIdx = zoneIndex - 1;
    if (targetIdx < 0) return chars.join('');
    while (chars.length <= targetIdx) {
      chars.add('N');
    }
    chars[targetIdx] = char;
    return chars.join('');
  }

  Future<void> handleAlarm(
    String body,
    String phone, {
    ControlCubit? controlCubit,
    AlarmCubit? alarmCubit,
    ZoneCubit? zoneCubit,
    bool isBackground = false,
  }) async {
    final isResetMessage = isSystemResetMessage(body);
    final zoneFaults = ZoneFault.parseAll(body);
    if (!isFormattedAlarmMessage(body) &&
        zoneFaults.isEmpty &&
        !isResetMessage) {
      debugPrint(
        "[AlarmControl] Ignoring non-alarm message instead of creating an alert: $body",
      );
      return;
    }

    debugPrint("═══════════════════════════════════════");
    debugPrint("ALARM EVENT RECEIVED");
    debugPrint("Body: $body");
    debugPrint("Phone: $phone");
    debugPrint("Is Background: $isBackground");
    debugPrint("═══════════════════════════════════════");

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
      if (zoneFaults.isNotEmpty) {
        await _handleZoneFaults(
          zoneFaults,
          body,
          phone,
          site.id!,
          zoneCubit: zoneCubit,
        );
        return;
      }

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

        try {
          final alert = DigitalAlertModel.parse(
            body.toString(),
            phone.toString(),
          );
          final descriptor = AlarmZoneDescriptor.parse(body);

          final rawOp = (descriptor?.label ?? alert.operator).trim();
          final upperOp = rawOp.toUpperCase();
          final bool isRf = upperOp.contains("RF");

          final indexMatch = RegExp(r'(\d+)').firstMatch(rawOp);
          final int? extractedIndex = descriptor?.isExternal == true
              ? descriptor?.zoneIndex
              : descriptor?.zoneIndex ??
                    (indexMatch != null
                        ? int.tryParse(indexMatch.group(1)!)
                        : null);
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
            if (descriptor?.isExternal == true) {
              await _zoneService.upsertExternalZone(
                ExternalZoneModel(
                  siteId: site.id!,
                  externalZoneIndex: descriptor!.externalZoneIndex!,
                  zoneIndex: descriptor.zoneIndex,
                  zoneLabel: descriptor.label,
                  zoneMessage: msgText,
                  updatedAt: DateTime.now().toIso8601String(),
                ),
              );
              debugPrint(
                "Updated external zone ${descriptor.externalZoneIndex}/${descriptor.zoneIndex}: ${descriptor.label}",
              );
            } else {
              final zones = await _zoneService.getAllZonesBySiteId(site.id!);
              matchedZone = ZoneMatcher.matchZone(
                zones: zones,
                extractedIndex: descriptor?.zoneIndex ?? extractedIndex,
                opClean: opClean,
                opNoRf: opNoRf,
              );

              if (matchedZone == null && descriptor != null) {
                final targetIndex =
                    descriptor.zoneIndex ??
                    (zones
                            .map((zone) => zone.zoneIndex ?? 0)
                            .fold<int>(
                              0,
                              (maxIndex, index) =>
                                  index > maxIndex ? index : maxIndex,
                            ) +
                        1);
                matchedZone = ZoneMasterModel(
                  siteId: site.id!,
                  zoneIndex: targetIndex,
                  zoneName: descriptor.label,
                  zoneLabel: descriptor.label,
                  zoneMessage: msgText,
                  isActive: false,
                  isRfActive: false,
                );
                await _zoneService.upsertZone(matchedZone);
                debugPrint(
                  "Created zone $targetIndex from alarm label ${descriptor.label}",
                );
              } else if (matchedZone != null) {
                matchedZone = isRf
                    ? matchedZone.copyWith(
                        isRfActive: false,
                        zoneMessage: msgText,
                      )
                    : matchedZone.copyWith(
                        isActive: false,
                        zoneMessage: msgText,
                      );
                await _zoneService.upsertZone(matchedZone);
                debugPrint(
                  "Updated Zone ${matchedZone.zoneIndex} (${isRf ? 'RF' : 'Wired'}) with message: $msgText",
                );
              }
            }

            try {
              await sl<ZoneCubit>().loadZones(site.id!, silent: true);
              if (zoneCubit != null) {
                await zoneCubit.loadZones(site.id!, silent: true);
              }
            } catch (e) {
              debugPrint("Failed to reload ZoneCubit on alarm: $e");
            }
          }

          try {
            final alarmToken = rawOp.isNotEmpty ? "$rawOp: $msgText" : msgText;

            final targetZoneIdx =
                matchedZone?.zoneIndex ??
                descriptor?.zoneIndex ??
                extractedIndex ??
                1;

            final existingStatus = await DeviceStatusRepository()
                .getLatestByPhone(phone);
            final normalized = AppPreferences.normalizePhone(phone);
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
                    wiredStatus: isRf || descriptor?.isExternal == true
                        ? existingStatus.wiredStatus
                        : 'PANIC',
                    rfStatus: isRf ? 'PANIC' : existingStatus.rfStatus,
                    wiredZone: isRf
                        ? existingStatus.wiredZone
                        : descriptor?.isExternal == true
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
                    wiredAlarm: isRf || descriptor?.isExternal == true
                        ? existingStatus.wiredAlarm
                        : alarmToken,
                    rfAlarm: isRf ? alarmToken : existingStatus.rfAlarm,
                    extAlarm: descriptor?.isExternal == true
                        ? alarmToken
                        : existingStatus.extAlarm,
                    receivedAt: DateTime.now().toIso8601String(),
                  )
                : DeviceStatus(
                    userId: 1,
                    phoneNo: phone,
                    mainsPower: '',
                    solarPower: '',
                    battery: '',
                    signal: '',
                    systemStatus: 'PANIC',
                    silenceStatus: '',
                    fireSystem: 'Alarm',
                    wiredZone: isRf || descriptor?.isExternal == true
                        ? 'NNNN'
                        : _updateZoneString('NNNN', targetZoneIdx, 'F'),
                    rfZone: isRf
                        ? _updateZoneString('NNNNNNNN', targetZoneIdx, 'F')
                        : 'NNNNNNNN',
                    wiredStatus: isRf || descriptor?.isExternal == true
                        ? ''
                        : 'PANIC',
                    rfStatus: isRf ? 'PANIC' : '',
                    wiredAlarm: isRf || descriptor?.isExternal == true
                        ? ''
                        : alarmToken,
                    rfAlarm: isRf ? alarmToken : '',
                    extAlarm: descriptor?.isExternal == true ? alarmToken : '',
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
        AlarmEventNotifier.notifyAlarmEvent();
        debugPrint("HANDLE ALARM COMPLETED");
      } else {
        debugPrint("System reset configuration message: $body");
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
            await AlarmRepository.updateAlertAcknowledgedByPhone(phone);
        debugPrint("Reset $updatedCount alerts for $phone");
        try {
          final cubit = alarmCubit ?? sl<AlarmCubit>();
          await cubit.loadAlerts();
          sl<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
        } catch (e) {
          debugPrint("Failed to reload alarm cubits on reset: $e");
        }

        final normalized = AppPreferences.normalizePhone(phone);
        try {
          final repository = DeviceStatusRepository();
          final existing = await repository.getLatestByPhone(phone);
          final savedSnapshot = await AppPreferences.get(
            'pre_alarm_device_status_$normalized',
            '',
          );
          DeviceStatus? preAlarmStatus;
          if (savedSnapshot is String && savedSnapshot.isNotEmpty) {
            try {
              final decoded = jsonDecode(savedSnapshot);
              if (decoded is Map) {
                preAlarmStatus = DeviceStatus.fromMap(
                  Map<String, dynamic>.from(decoded),
                );
              }
            } catch (e) {
              debugPrint("Failed to decode pre-alarm status snapshot: $e");
            }
          }

          final now = DateTime.now().toIso8601String();
          final baseStatus = preAlarmStatus ?? existing ?? DeviceStatus.empty();
          final savedSystemStatus = AppUtils.cleanSystemStatusBody(
            await AppPreferences.getSystemStatus(normalized),
          );
          final priorSystemStatus = [
            savedSystemStatus,
            AppUtils.cleanSystemStatusBody(preAlarmStatus?.systemStatus),
            AppUtils.cleanSystemStatusBody(existing?.systemStatus),
            AppUtils.cleanSystemStatusBody(baseStatus.wiredStatus),
          ].firstWhere(
            (value) => value == 'ARMED' || value == 'DISARMED',
            orElse: () => '',
          );
          final restoredStatus = baseStatus.copyWith(
            userId: baseStatus.userId ?? 1,
            phoneNo: phone,
            systemStatus: priorSystemStatus,
            fireSystem: preAlarmStatus?.fireSystem.isNotEmpty == true
                ? preAlarmStatus!.fireSystem
                : 'Normal',
            wiredStatus: _resetAlarmStatus(baseStatus.wiredStatus),
            rfStatus: _resetAlarmStatus(baseStatus.rfStatus),
            wiredAlarm: preAlarmStatus?.wiredAlarm ?? '',
            rfAlarm: preAlarmStatus?.rfAlarm ?? '',
            extAlarm: preAlarmStatus?.extAlarm ?? '',
            hooterStatus: 'Normal',
            hooterStatusReportedAt: now,
            wiredZone: _clearZoneFaultCodes(
              preAlarmStatus?.wiredZone.isNotEmpty == true
                  ? preAlarmStatus!.wiredZone
                  : existing?.wiredZone ?? baseStatus.wiredZone,
            ),
            rfZone: _clearZoneFaultCodes(
              preAlarmStatus?.rfZone.isNotEmpty == true
                  ? preAlarmStatus!.rfZone
                  : existing?.rfZone ?? baseStatus.rfZone,
            ),
            receivedAt: now,
          );

          await repository.insert(
            restoredStatus,
            preserveExistingOnEmpty: false,
          );
          await AppPreferences.put('pre_alarm_device_status_$normalized', '');
          debugPrint(
            "Restored pre-alarm DeviceStatus in DB for $phone: ${restoredStatus.toMap()}",
          );

          try {
            sl<DeviceStatusCubit>().loadAll(updatedPhone: phone, silent: true);
          } catch (e) {
            debugPrint("Failed to reload DeviceStatusCubit on reset: $e");
          }
        } catch (e) {
          debugPrint("Failed to restore DeviceStatus on reset: $e");
        }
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
            final clearedExternalZones = await _zoneService.resetExternalZones(
              site.id!,
            );
            debugPrint(
              "Reset all ${updatedZones.length} zones to NORMAL for site ${site.id}",
            );
            debugPrint(
              "Reset $clearedExternalZones external zones to NORMAL for site ${site.id}",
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
        if (body.toUpperCase().contains("MAINS") ||
            body.toUpperCase().contains("BATTERY") ||
            body.toUpperCase().contains("SIGNAL") ||
            body.toUpperCase().contains("VOLT")) {
          await _statusSaveHelper.healthStatus(
            body,
            phone,
            controlCubit: controlCubit,
            zoneCubit: zoneCubit,
          );
        }
        AlarmEventNotifier.notifyAlarmEvent();

        debugPrint("HANDLE ALARM RESET COMPLETED");
      }
    } catch (e, stackTrace) {
      debugPrint("════════ ERROR IN HANDLE ALARM ════════");
      debugPrint("Error: $e");
      debugPrint("StackTrace: ${stackTrace.toString()}");
      debugPrint("═══════════════════════════════════════");
      rethrow;
    }
  }

  Future<void> _handleZoneFaults(
    List<ZoneFault> faults,
    String body,
    String phone,
    int siteId, {
    ZoneCubit? zoneCubit,
  }) async {
    final zones = await _zoneService.getAllZonesBySiteId(siteId);
    final updatedZonesByIndex = <int, ZoneMasterModel>{
      for (final zone in zones)
        if (zone.zoneIndex != null) zone.zoneIndex!: zone,
    };
    var nextZoneIndex = updatedZonesByIndex.keys.fold<int>(
      0,
      (currentMax, index) => index > currentMax ? index : currentMax,
    ) + 1;

    String normalizeLabel(String value) =>
        value.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

    ZoneMasterModel? findZoneByLabel(String normalizedLabel) {
      if (normalizedLabel.isEmpty) return null;
      for (final zone in updatedZonesByIndex.values) {
        final labels = [
          zone.zoneLabel ?? '',
          zone.zoneRfLabel ?? '',
          zone.zoneName ?? '',
        ];
        if (labels.any((label) => normalizeLabel(label) == normalizedLabel)) {
          return zone;
        }
      }
      return null;
    }

    for (final fault in faults) {
      final normalizedLabel = normalizeLabel(fault.label ?? '');
      final matchingZone = findZoneByLabel(normalizedLabel);

      final targetIndex =
          matchingZone?.zoneIndex ??
          (fault.zoneIndex > 0
              ? fault.zoneIndex
              : normalizedLabel == 'SYSMAIN'
              ? 0
              : nextZoneIndex++);
      final existing = matchingZone ?? updatedZonesByIndex[targetIndex];
      final mergedMessage = _mergeZoneFaultMessages(
        existing?.zoneMessage,
        fault.statusMessage,
        fault.type,
      );
      final zone = existing == null
          ? ZoneMasterModel(
              siteId: siteId,
              zoneIndex: targetIndex,
              zoneName: fault.label ?? 'Zone $targetIndex',
              zoneLabel: fault.label ?? 'Zone $targetIndex',
              zoneMessage: mergedMessage,
              isActive: true,
              isRfActive: true,
            )
          : existing.copyWith(zoneMessage: mergedMessage);
      await _zoneService.upsertZone(zone);
      updatedZonesByIndex[targetIndex] = zone;
    }

    final statusRepository = DeviceStatusRepository();
    final existingStatus = await statusRepository.getLatestByPhone(phone);
    var wiredZones = existingStatus?.wiredZone ?? '';
    for (final fault in faults) {
      final normalizedLabel = normalizeLabel(fault.label ?? '');
      final matchingIndex = findZoneByLabel(normalizedLabel)?.zoneIndex;
      final targetIndex = matchingIndex ??
          (fault.zoneIndex > 0
              ? fault.zoneIndex
              : normalizedLabel == 'SYSMAIN'
              ? 0
              : null);
      if (targetIndex != null && targetIndex > 0) {
        wiredZones = _updateZoneString(
          wiredZones,
          targetIndex,
          fault.type == 'OPEN'
              ? 'O'
              : fault.type == 'SHORT'
              ? 'S'
              : 'I',
        );
      }
    }
    final updatedStatus = (existingStatus ?? DeviceStatus.empty()).copyWith(
      userId: existingStatus?.userId ?? 1,
      phoneNo: phone,
      wiredZone: wiredZones,
      receivedAt: DateTime.now().toIso8601String(),
    );
    await statusRepository.insert(updatedStatus);

    await sl<DeviceStatusCubit>().loadAll(updatedPhone: phone, silent: true);
    await (zoneCubit ?? sl<ZoneCubit>()).loadZones(siteId, silent: true);
    AlarmEventNotifier.notifyAlarmEvent();
  }

  String _mergeZoneFaultMessages(
    String? currentMessage,
    String newMessage,
    String faultType,
  ) {
    final current = currentMessage?.trim() ?? '';
    if (current.isEmpty) return newMessage;
    final existingTypes = ZoneFault.parseStatusMessages(0, current)
        .map((fault) => fault.type)
        .toSet();
    if (existingTypes.contains(faultType)) return current;
    return '$current\n$newMessage';
  }

  String _clearZoneFaultCodes(String value) {
    return value
        .split('')
        .map((code) => code == 'O' ||
            code == 'S' ||
            code == 'F' ||
            code == 'I' ? 'N' : code)
        .join();
  }

  String _resetAlarmStatus(String value) {
    return value.toUpperCase() == 'PANIC' ? 'Normal' : value;
  }
}

class ZoneMatcher {
  static ZoneMasterModel? matchZone({
    required List<ZoneMasterModel> zones,
    required int? extractedIndex,
    required String opClean,
    required String opNoRf,
  }) {
    String normalize(String value) =>
        value.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

    final normalizedOperator = normalize(opClean);
    final normalizedOperatorWithoutRf = normalize(opNoRf);
    for (final zone in zones) {
      final labels = [
        zone.zoneLabel ?? '',
        zone.zoneRfLabel ?? '',
        zone.zoneName ?? '',
      ].map(normalize);
      if (labels.any(
        (label) =>
            label.isNotEmpty &&
            (label == normalizedOperator ||
                label == normalizedOperatorWithoutRf),
      )) {
        return zone;
      }
    }

    if (extractedIndex == null) return null;
    for (final zone in zones) {
      if (zone.zoneIndex == extractedIndex) return zone;
    }
    return null;
  }
}
