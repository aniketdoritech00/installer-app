import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/zone_fault.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/core/helper/device_control.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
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
      final isResetMessage = body.toUpperCase().contains('RESET');
      var deviceStatus = SmsParser.parseSmsResponse(1, phone, body);
      final existingStatus = await _repo.getLatestByPhone(phone);
      if (isResetMessage) {
        final now = DateTime.now().toIso8601String();
        deviceStatus = (existingStatus ?? DeviceStatus.empty()).copyWith(
          userId: existingStatus?.userId ?? 1,
          phoneNo: phone,
          hooterStatus: 'Normal',
          hooterStatusReportedAt: now,
          receivedAt: now,
        );
      } else if (existingStatus != null) {
        deviceStatus = deviceStatus.copyWith(
          mainsPower: _reportedOrExisting(
            deviceStatus.mainsPower,
            existingStatus.mainsPower,
          ),
          solarPower: _reportedOrExisting(
            deviceStatus.solarPower,
            existingStatus.solarPower,
          ),
          battery: _reportedOrExisting(
            deviceStatus.battery,
            existingStatus.battery,
          ),
          signal: _reportedOrExisting(
            deviceStatus.signal,
            existingStatus.signal,
          ),
          systemStatus: _reportedOrExisting(
            deviceStatus.systemStatus,
            existingStatus.systemStatus,
          ),
          silenceStatus: _reportedOrExisting(
            deviceStatus.silenceStatus,
            existingStatus.silenceStatus,
          ),
          hooterStatus: _reportedOrExisting(
            deviceStatus.hooterStatus,
            existingStatus.hooterStatus,
          ),
          hooterStatusReportedAt: deviceStatus.hooterStatus.isNotEmpty
              ? deviceStatus.receivedAt
              : existingStatus.hooterStatusReportedAt,
          fireSystem: _reportedOrExisting(
            deviceStatus.fireSystem,
            existingStatus.fireSystem,
          ),
          wiredZone: _reportedOrExisting(
            deviceStatus.wiredZone,
            existingStatus.wiredZone,
          ),
          rfZone: _reportedOrExisting(
            deviceStatus.rfZone,
            existingStatus.rfZone,
          ),
          wiredStatus: _reportedOrExisting(
            deviceStatus.wiredStatus,
            existingStatus.wiredStatus,
          ),
          rfStatus: _reportedOrExisting(
            deviceStatus.rfStatus,
            existingStatus.rfStatus,
          ),
          wiredAlarm: _reportedOrExisting(
            deviceStatus.wiredAlarm,
            existingStatus.wiredAlarm,
          ),
          rfAlarm: _reportedOrExisting(
            deviceStatus.rfAlarm,
            existingStatus.rfAlarm,
          ),
          extAlarm: _reportedOrExisting(
            deviceStatus.extAlarm,
            existingStatus.extAlarm,
          ),
        );
      } else if (deviceStatus.hooterStatus.trim().isNotEmpty) {
        deviceStatus = deviceStatus.copyWith(
          hooterStatusReportedAt: deviceStatus.receivedAt,
        );
      }

      final reportedSystemState = AppUtils.cleanSystemStatusBody(
        deviceStatus.systemStatus,
      );
      deviceStatus = deviceStatus.copyWith(
        wiredStatus:
            reportedSystemState == 'ARMED' || reportedSystemState == 'DISARMED'
            ? reportedSystemState
            : deviceStatus.wiredStatus,
        wiredAlarm: _isExplicitlyEmptyField(body, 'Wired Alarm')
            ? ''
            : deviceStatus.wiredAlarm,
        rfAlarm: _isExplicitlyEmptyField(body, 'RF Alarm')
            ? ''
            : deviceStatus.rfAlarm,
        extAlarm: _isExplicitlyEmptyField(body, 'Ext Alarm')
            ? ''
            : deviceStatus.extAlarm,
      );

      debugPrint("Parsed DeviceStatus: ${deviceStatus.toMap()}");

      final normalized = AppPreferences.normalizePhone(phone);

      if (isResetMessage) {
        await AlarmRepository.updateAlertAcknowledgedByPhone(phone);
        try {
          sl<AlarmCubit>().loadAlerts();
          sl<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
        } catch (_) {}

        await _repo.insert(deviceStatus);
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
                .map(
                  (z) => z.copyWith(
                    isActive: true,
                    isRfActive: true,
                    zoneMessage: '',
                  ),
                )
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
          "System Reset processed: Hooter set to Normal; other Health Details preserved for $phone",
        );
      } else {
        await _repo.insert(
          deviceStatus,
          preserveExistingOnEmpty: false,
        );

        if (deviceStatus.systemStatus.isNotEmpty) {
          await AppPreferences.setSystemStatus(
            normalized,
            deviceStatus.systemStatus,
          );
        }
      }

      if (!isResetMessage) {
        // --- Sync Zone Alarm States & Counts from Health Status ---
        try {
          final site = await _siteRepo.getByPhone(phone);
          if (site != null && site.id != null) {
            final zones = await _zoneService.getAllZonesBySiteId(site.id!);

            final wiredAlarm = deviceStatus.wiredAlarm.toUpperCase().trim();
            final rfAlarm = deviceStatus.rfAlarm.toUpperCase().trim();
            final extAlarm = deviceStatus.extAlarm.toUpperCase().trim();

            final wiredTokens = _extractTokens(wiredAlarm);
            final rfTokens = _extractTokens(rfAlarm);
            final extTokens = _extractTokens(extAlarm);

            final List<ZoneMasterModel> updatedZones = zones.map((zone) {
              final wiredLabel = (zone.zoneLabel ?? '').trim().toUpperCase();
              final rfLabel = (zone.zoneRfLabel ?? '').trim().toUpperCase();
              final zoneName = (zone.zoneName ?? '').trim().toUpperCase();

              // Match Wired strictly against wiredLabel or zoneName (NOT rfLabel)
              bool hasWiredAlarm = false;
              for (var token in wiredTokens) {
                if ((wiredLabel.isNotEmpty &&
                        (token == wiredLabel ||
                            wiredLabel.contains(token) ||
                            token.contains(wiredLabel))) ||
                    (zoneName.isNotEmpty &&
                        (token == zoneName ||
                            zoneName.contains(token) ||
                            token.contains(zoneName)))) {
                  hasWiredAlarm = true;
                  break;
                }
              }

              // Match RF strictly against rfLabel or zoneName (NOT wiredLabel)
              bool hasRfAlarm = false;
              for (var token in rfTokens) {
                if ((rfLabel.isNotEmpty &&
                        (token == rfLabel ||
                            rfLabel.contains(token) ||
                            token.contains(rfLabel))) ||
                    (zoneName.isNotEmpty &&
                        (token == zoneName ||
                            zoneName.contains(token) ||
                            token.contains(zoneName)))) {
                  hasRfAlarm = true;
                  break;
                }
              }

              // Match Ext
              bool hasExtAlarm = false;
              for (var token in extTokens) {
                if ((wiredLabel.isNotEmpty &&
                        (token == wiredLabel || wiredLabel.contains(token))) ||
                    (rfLabel.isNotEmpty &&
                        (token == rfLabel || rfLabel.contains(token))) ||
                    (zoneName.isNotEmpty &&
                        (token == zoneName || zoneName.contains(token)))) {
                  hasExtAlarm = true;
                  break;
                }
              }

              final newIsActive = hasWiredAlarm
                  ? false
                  : (hasExtAlarm ? false : true);
              final newIsRfActive = hasRfAlarm
                  ? false
                  : (hasExtAlarm ? false : true);

              final zoneFaultMessage =
                  ZoneFault.typeFromStatusMessage(zone.zoneMessage) != null
                  ? zone.zoneMessage
                  : '';
              return zone.copyWith(
                isActive: newIsActive,
                isRfActive: newIsRfActive,
                zoneMessage: zoneFaultMessage,
              );
            }).toList();

            if (updatedZones.isNotEmpty) {
              await _zoneService.upsertZones(updatedZones);
              debugPrint(
                "Updated zone alarm states from health status for site ${site.id}",
              );
            }

            if (zoneCubit != null) {
              zoneCubit.loadZones(site.id!);
            }
          }
        } catch (e) {
          debugPrint("Failed to sync zone states in healthStatus: $e");
        }
        // ------------------------------------------------------
      }

      if (cubit != null) {
        debugPrint("Refreshing UI via cubit.loadAll(updatedPhone: $phone)");
        await cubit.loadAll(updatedPhone: phone);
      }

      if (!isResetMessage && deviceStatus.systemStatus.isNotEmpty) {
        await _deviceControl.deviceControlFun(
          deviceStatus.systemStatus,
          phone,
          controlCubit: controlCubit,
        );
      }
    } catch (e, stack) {
      debugPrint(" Error in healthStatus(): $e");
      debugPrint(stack.toString());
      rethrow;
    }
  }

  bool _isExplicitlyEmptyField(String body, String label) {
    for (final line in body.split(RegExp(r'\r?\n'))) {
      final separator = line.indexOf(':');
      if (separator < 0) continue;
      if (line.substring(0, separator).trim().toLowerCase() ==
              label.toLowerCase() &&
          line.substring(separator + 1).trim().isEmpty) {
        return true;
      }
    }
    return false;
  }

  String _reportedOrExisting(String reported, String existing) =>
      reported.trim().isNotEmpty ? reported : existing;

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
