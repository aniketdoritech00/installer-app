import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/db/db_model/settings_model/zone_master_model.dart';
import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/repository/zone_label_repo.dart';
import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:flutter/foundation.dart';
import '../cubits/controls/controls_cubit.dart';
import '../cubits/device_status/device_status_cubit.dart';
import '../db/db_model/device_status_model.dart';
import '../repository/device_status_log.dart';

class StatusSaveHelper {
  final DeviceStatusRepository repo = DeviceStatusRepository();

  Future<void> healthStatus(
    String body,
    String phone, {
    DeviceStatusCubit? cubit,
    ControlCubit? controlCubit,
    ZoneCubit? zoneCubit,
  }) async {
    try {
      final deviceStatus = parseSmsResponse(1, phone, body);

      print("Parsed DeviceStatus: ${deviceStatus.toMap()}");

      await repo.insert(deviceStatus);

      print(" Inserted into DB successfully");

      final normalized = AppPreferences.normalizePhone(phone);
      if (deviceStatus.systemStatus.isNotEmpty) {
        await AppPreferences.setSystemStatus(
          normalized,
          deviceStatus.systemStatus,
        );
      }

      // --- NEW: Sync Zone Alarm States from Health Status ---
      try {
        final site = await SiteRepository().getByPhone(phone);
        if (site != null && site.id != null) {
          final zoneService = ZoneService();
          final zones = await zoneService.getAllZonesBySiteId(site.id!);

          final wiredAlarm = deviceStatus.wiredAlarm.toUpperCase().trim();
          final rfAlarm = deviceStatus.rfAlarm.toUpperCase().trim();

          // Extract alarm tokens (split by comma if present)
          List<String> extractTokens(String str) {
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

          final wiredTokens = extractTokens(wiredAlarm);
          final rfTokens = extractTokens(rfAlarm);

          final Set<String> matchedWiredTokens = {};
          final Set<String> matchedRfTokens = {};

          final List<ZoneMasterModel> updatedZones = zones.map((zone) {
            final wiredLabel = (zone.zoneLabel ?? '').trim().toUpperCase();
            final rfLabel = (zone.zoneRfLabel ?? '').trim().toUpperCase();
            final zoneName = (zone.zoneName ?? '').trim().toUpperCase();

            // Match Wired - Check ALL label fields for the token
            bool hasWiredAlarm = false;
            for (var token in wiredTokens) {
              if ((wiredLabel.isNotEmpty && token == wiredLabel) ||
                  (rfLabel.isNotEmpty && token == rfLabel) ||
                  (zoneName.isNotEmpty && token == zoneName) ||
                  (wiredLabel.isNotEmpty && token.contains(wiredLabel)) ||
                  (rfLabel.isNotEmpty && token.contains(rfLabel))) {
                hasWiredAlarm = true;
                matchedWiredTokens.add(token);
                break;
              }
            }

            // Match RF - Check ALL label fields for the token
            bool hasRfAlarm = false;
            for (var token in rfTokens) {
              if ((rfLabel.isNotEmpty && token == rfLabel) ||
                  (wiredLabel.isNotEmpty && token == wiredLabel) ||
                  (zoneName.isNotEmpty && token == zoneName) ||
                  (rfLabel.isNotEmpty && token.contains(rfLabel)) ||
                  (wiredLabel.isNotEmpty && token.contains(wiredLabel))) {
                hasRfAlarm = true;
                matchedRfTokens.add(token);
                break;
              }
            }

            String? msg;
            if (hasWiredAlarm && hasRfAlarm) {
              msg = "Wired & RF Alarm";
            } else if (hasWiredAlarm) {
              msg = "Wired Alarm";
            } else if (hasRfAlarm) {
              msg = "RF Alarm";
            }

            return zone.copyWith(
              isActive: !hasWiredAlarm,
              isRfActive: !hasRfAlarm,
              zoneMessage: msg ?? '',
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
                  isActive: false,
                  // In alarm
                  isRfActive: true,
                  zoneMessage: "Wired Alarm",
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
                  isRfActive: false,
                  // In alarm
                  zoneMessage: "RF Alarm",
                ),
              );
            }
          }

          await zoneService.upsertZones(updatedZones);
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
        print("Refreshing UI via cubit.loadAll(updatedPhone: $phone)");
        await cubit.loadAll(updatedPhone: phone);
      }

      if (controlCubit != null) {
        print("Updating ControlCubit status for toggle visibility");
        await controlCubit.loadStatus(phoneNo: phone, body: body);
      } else {
        print(" Cubit/ControlCubit is null (probably background SMS)");
      }
    } catch (e, stack) {
      print(" Error in healthStatus(): $e");
      print(stack);
    }
  }
}

// class StatusSaveHelper {
//   final DeviceStatusRepository repo = DeviceStatusRepository();
//
//   Future<void> healthStatus(
//     String body,
//     String phone, {
//     DeviceStatusCubit? cubit,
//   }) async {
//     print("Save sms helth called inside health statsuss sms");
//     final deviceStatus = parseSmsResponse(
//       1,
//       phone,
//       body ?? '', // adjust field name
//     );
//
//     await repo.insert(deviceStatus);
//     if (cubit != null) {
//       await cubit.loadAll();
//     }
//   }
// }
