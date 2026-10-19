import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/core/helper/device_control.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';

class StatusSaveHelper {
  final DeviceStatusRepository _repo;
  final SiteRepository _siteRepo;
  final ZoneService _zoneService;
  final DeviceControl _deviceControl;

  StatusSaveHelper({
    DeviceStatusRepository? repo,
    SiteRepository? siteRepo,
    ZoneService? zoneService,
    DeviceControl? deviceControl,
  }) : _repo = repo ?? DeviceStatusRepository(),
       _siteRepo = siteRepo ?? SiteRepository(),
       _zoneService = zoneService ?? ZoneService(),
       _deviceControl = deviceControl ?? DeviceControl();

  Future<void> healthStatus(
    String body,
    String phone, {
    DeviceStatusCubit? cubit,
    ControlCubit? controlCubit,
    ZoneCubit? zoneCubit,
  }) async {
    try {
      final deviceStatus = SmsParser.parseSmsResponse(1, phone, body);

      debugPrint("Parsed DeviceStatus: ${deviceStatus.toMap()}");

      final normalized = AppPreferences.normalizePhone(phone);

      if (body.toUpperCase().contains('SYSTEM RESET') ||
          body.toUpperCase().contains('RESET')) {
        await AlarmRepository.updateAlertAknowledgedByPhone(phone);
        await AppPreferences.setSystemStatus(normalized, 'Normal');
        try {
          sl<AlarmCubit>().loadAlerts();
          sl<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
        } catch (_) {}

        // Fetch existing status and preserve solar, battery, signal, silence, hooter
        final existing = await _repo.getLatestByPhone(phone);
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
            : deviceStatus;

        await _repo.insert(resetStatus);
        try {
          sl<DeviceStatusCubit>().loadAll(updatedPhone: phone, silent: true);
          cubit?.loadAll(updatedPhone: phone, silent: true);
        } catch (_) {}

        // Reset all zones to active/normal for this site
        final site = await _siteRepo.getByPhone(phone);
        if (site != null && site.id != null) {
          final zones = await _zoneService.getAllZonesBySiteId(site.id!);
          if (zones.isNotEmpty) {
            final resetZones = zones
                .map((z) => z.copyWith(
                      isActive: true,
                      isRfActive: true,
                      zoneMessage: '',
                    ))
                .toList();
            await _zoneService.upsertZones(resetZones);
            try {
              sl<ZoneCubit>().loadZones(site.id!, silent: true);
              if (zoneCubit != null) {
                zoneCubit.loadZones(site.id!, silent: true);
              }
            } catch (_) {}
          }
        }

        AlarmEventNotifier.notifyAlarmEvent();

        debugPrint(
            "System Reset processed: Main Power, System, Wired Zone & RF Zone reset to Normal. Other metrics preserved for $phone");
      } else {
        await _repo.insert(deviceStatus);

        if (deviceStatus.systemStatus.isNotEmpty) {
          await AppPreferences.setSystemStatus(
            normalized,
            deviceStatus.systemStatus,
          );
        }
      }

      // --- Sync Zone Alarm States & Counts from Health Status ---
      try {
        final site = await _siteRepo.getByPhone(phone);
        if (site != null && site.id != null) {
          // Dynamic Zone Count Auto-Sync from Received SMS Status
          int rxZoneCount = 0;
          if (deviceStatus.wiredZone.isNotEmpty) {
            rxZoneCount = deviceStatus.wiredZone.length;
          }
          if (deviceStatus.rfZone.isNotEmpty &&
              deviceStatus.rfZone.length > rxZoneCount) {
            rxZoneCount = deviceStatus.rfZone.length;
          }

          if (rxZoneCount > 0) {
            await _zoneService.insertAllZones(
              siteId: site.id!,
              zoneCount: rxZoneCount,
            );
            await _zoneService.deleteZonesBeyondIndex(site.id!, rxZoneCount);
            await _siteRepo.updateNumberOfZone(
              site.id!,
              rxZoneCount.toString(),
            );
          }

          final allZones = await _zoneService.getAllZonesBySiteId(site.id!);
          final zones = (rxZoneCount > 0)
              ? allZones.where((z) => (z.zoneIndex ?? 0) <= rxZoneCount).toList()
              : allZones;

          if (zones.isEmpty) {
            final siteCount = int.tryParse(site.numberOfZone);
            if (siteCount != null && siteCount > 0) {
              await _zoneService.insertAllZones(
                siteId: site.id!,
                zoneCount: siteCount,
              );
            }
          }

          final wiredAlarm = deviceStatus.wiredAlarm.toUpperCase().trim();
          final rfAlarm = deviceStatus.rfAlarm.toUpperCase().trim();
          final extAlarm = deviceStatus.extAlarm.toUpperCase().trim();

          final wiredTokens = _extractTokens(wiredAlarm);
          final rfTokens = _extractTokens(rfAlarm);
          final extTokens = _extractTokens(extAlarm);

          final Set<String> matchedWiredTokens = {};
          final Set<String> matchedRfTokens = {};
          final Set<String> matchedExtTokens = {};

          final List<ZoneMasterModel> updatedZones = zones.map((zone) {
            final wiredLabel = (zone.zoneLabel ?? '').trim().toUpperCase();
            final rfLabel = (zone.zoneRfLabel ?? '').trim().toUpperCase();
            final zoneName = (zone.zoneName ?? '').trim().toUpperCase();

            // Match Wired strictly against wiredLabel or zoneName (NOT rfLabel)
            bool hasWiredAlarm = false;
            for (var token in wiredTokens) {
              if ((wiredLabel.isNotEmpty && (token == wiredLabel || wiredLabel.contains(token) || token.contains(wiredLabel))) ||
                  (zoneName.isNotEmpty && (token == zoneName || zoneName.contains(token) || token.contains(zoneName)))) {
                hasWiredAlarm = true;
                matchedWiredTokens.add(token);
                break;
              }
            }

            // Match RF strictly against rfLabel or zoneName (NOT wiredLabel)
            bool hasRfAlarm = false;
            for (var token in rfTokens) {
              if ((rfLabel.isNotEmpty && (token == rfLabel || rfLabel.contains(token) || token.contains(rfLabel))) ||
                  (zoneName.isNotEmpty && (token == zoneName || zoneName.contains(token) || token.contains(zoneName)))) {
                hasRfAlarm = true;
                matchedRfTokens.add(token);
                break;
              }
            }

            // Match Ext
            bool hasExtAlarm = false;
            for (var token in extTokens) {
              if ((wiredLabel.isNotEmpty && (token == wiredLabel || wiredLabel.contains(token))) ||
                  (rfLabel.isNotEmpty && (token == rfLabel || rfLabel.contains(token))) ||
                  (zoneName.isNotEmpty && (token == zoneName || zoneName.contains(token)))) {
                hasExtAlarm = true;
                matchedExtTokens.add(token);
                break;
              }
            }

            final newIsActive = hasWiredAlarm ? false : (hasExtAlarm ? false : true);
            final newIsRfActive = hasRfAlarm ? false : (hasExtAlarm ? false : true);

            return zone.copyWith(
              isActive: newIsActive,
              isRfActive: newIsRfActive,
              zoneMessage: '',
            );
          }).toList();

          // Dynamically add new zones for unmatched alarm tokens
          int nextIndex = 1;
          if (zones.isNotEmpty) {
            nextIndex = zones
                    .map((e) => e.zoneIndex ?? 0)
                    .reduce((a, b) => a > b ? a : b) +
                1;
          }
          for (var token in wiredTokens) {
            if (!matchedWiredTokens.contains(token)) {
              updatedZones.add(
                ZoneMasterModel(
                  siteId: site.id,
                  zoneIndex: nextIndex++,
                  zoneName: token,
                  zoneLabel: token,
                  isActive: false, // In alarm
                  isRfActive: true,
                  zoneMessage: '',
                ),
              );
            }
          }

          for (var token in rfTokens) {
            if (!matchedRfTokens.contains(token)) {
              updatedZones.add(
                ZoneMasterModel(
                  siteId: site.id,
                  zoneIndex: nextIndex++,
                  zoneName: token,
                  zoneRfLabel: token,
                  isActive: true,
                  isRfActive: false, // In alarm
                  zoneMessage: '',
                ),
              );
            }
          }

          for (var token in extTokens) {
            if (!matchedExtTokens.contains(token)) {
              updatedZones.add(
                ZoneMasterModel(
                  siteId: site.id,
                  zoneIndex: nextIndex++,
                  zoneName: token,
                  zoneLabel: token,
                  isActive: false, // In alarm
                  isRfActive: true,
                  zoneMessage: '',
                ),
              );
            }
          }

          await _zoneService.upsertZones(updatedZones);
          debugPrint(
            "Synced zone states from health status for site ${site.id}",
          );

          if (zoneCubit != null) {
            zoneCubit.loadZones(site.id!);
          }
        }
      } catch (e) {
        debugPrint("Failed to sync zone states in healthStatus: $e");
      }
      // ------------------------------------------------------

      if (cubit != null) {
        debugPrint("Refreshing UI via cubit.loadAll(updatedPhone: $phone)");
        await cubit.loadAll(updatedPhone: phone);
      }

      // Always run DeviceControl to update preferences and DB even in background
      final statusMsg = deviceStatus.systemStatus.isNotEmpty
          ? deviceStatus.systemStatus
          : body;
      await _deviceControl.deviceControlFun(
        statusMsg,
        phone,
        controlCubit: controlCubit,
      );
    } catch (e, stack) {
      debugPrint(" Error in healthStatus(): $e");
      debugPrint(stack.toString());
    }
  }

  // Extract alarm tokens (split by comma if present)
  List<String> _extractTokens(String str) {
    if (str.isEmpty) return [];
    if (str.contains(',')) {
      return str
          .split(',')
          .map((e) => e.trim().toUpperCase())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [str.trim().toUpperCase()];
  }
}
