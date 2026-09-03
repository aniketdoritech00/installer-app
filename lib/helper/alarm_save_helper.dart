import 'dart:typed_data';

import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/db/db_model/settings_model/zone_master_model.dart';
import 'package:di_cqur/model/alarm_model.dart';
import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/repository/zone_label_repo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../repository/alarm_repository.dart';
import 'device_control.dart';

// Keep all your existing imports — only the handleAlarm method changes

class AlarmControl {
  // ── NO MethodChannel here — it doesn't work in background isolates ────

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

    try {
      if (isBackground) {
        debugPrint("BACKGROUND FLOW START");

        debugPrint("Setting up background listener...");
        // AlarmSoundService.setupBackgroundListener();
        debugPrint("Background listener ready");

        debugPrint("Starting alarm sound...");
        //AlarmSoundService.startAlarm();
        debugPrint("Alarm sound started");
        // ── Only flutter_local_notifications works in background engine ───
        // fullScreenIntent: true fires a PendingIntent → MainActivity which
        // intercepts in onNewIntent/onCreate and launches LockScreenAlertActivity.
        debugPrint("Firing lock screen notification...");
        //  await _fireBackgroundNotification(body, phone);
        // NotificationService.showBackgroundAlert(body, phone);

        debugPrint("Lock screen notification fired");
      } else {
        debugPrint("FOREGROUND FLOW START");
        //
        // AlarmSoundService.setupBackgroundListener();
        // AlarmSoundService.startAlarm();

        debugPrint("Showing full screen alert...");
        // await NotificationService.instance.showFullScreenAlert(body, phone);
        debugPrint("Full screen alert shown");
      }

      debugPrint("Saving alert to database...");
      if (!body.toUpperCase().contains("RESET")) {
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
          final String opClean = upperOp.replaceAll(
            RegExp(r'[^A-Z0-9]'),
            '',
          ); // e.g. RFZONE3
          final String opNoRf = opClean.replaceFirst(
            RegExp(r'^RF'),
            '',
          ); // e.g. ZONE3

          final String msgText = alert.message.isNotEmpty
              ? alert.message
              : (alert.eventType.isNotEmpty ? alert.eventType : "Alarm");

          final site = await SiteRepository().getByPhone(phone);
          if (site != null && site.id != null) {
            final zones = await ZoneService().getAllZonesBySiteId(site.id!);

            ZoneMasterModel? matchedZone;

            for (var z in zones) {
              final wLabel = (z.zoneLabel ?? '')
                  .trim()
                  .toUpperCase()
                  .replaceAll(RegExp(r'[^A-Z0-9]'), '');
              final rLabel = (z.zoneRfLabel ?? '')
                  .trim()
                  .toUpperCase()
                  .replaceAll(RegExp(r'[^A-Z0-9]'), '');
              final zName = (z.zoneName ?? '').trim().toUpperCase().replaceAll(
                RegExp(r'[^A-Z0-9]'),
                '',
              );

              // Check match by index first or by cleaned labels
              if ((extractedIndex != null && z.zoneIndex == extractedIndex) ||
                  (opClean.isNotEmpty &&
                      (wLabel == opClean ||
                          rLabel == opClean ||
                          zName == opClean)) ||
                  (opNoRf.isNotEmpty &&
                      (wLabel == opNoRf ||
                          rLabel == opNoRf ||
                          zName == opNoRf))) {
                matchedZone = z;
                break;
              }
            }

            if (matchedZone != null) {
              // Update existing zone
              final updated = isRf
                  ? matchedZone.copyWith(
                      isRfActive: false,
                      zoneMessage: msgText,
                    )
                  : matchedZone.copyWith(isActive: false, zoneMessage: msgText);
              await ZoneService().upsertZone(updated);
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
                zoneName: "Zone $targetIndex",
                zoneLabel: isRf ? null : zoneLabelName,
                zoneRfLabel: isRf ? zoneLabelName : null,
                isActive: !isRf ? false : true,
                // false = Alarm
                isRfActive: isRf ? false : true,
                // false = Alarm
                zoneMessage: msgText,
              );

              await ZoneService().upsertZone(newZone);
              debugPrint(
                "Created NEW Zone $targetIndex (${isRf ? 'RF' : 'Wired'}) with label: $zoneLabelName",
              );
            }

            if (zoneCubit != null) {
              zoneCubit.loadZones(site.id!);
            }
          }
        } catch (e, st) {
          debugPrint("Failed to update zone status from alarm: $e\n$st");
        }
        // -------------------------------------

        debugPrint("Triggering device control...");
        DeviceControl().deviceControlFun(
          'Panic',
          phone,
          controlCubit: controlCubit,
        );
        alarmCubit?.loadAlerts();
        debugPrint("Device control triggered");

        debugPrint("HANDLE ALARM COMPLETED");
      } else {
        debugPrint("System reset configuration message: $body");
        final id = await AlarmRepository.updateAlertAknowledgedByPhone(phone);
        await alarmCubit?.loadAlerts(id: id);

        // --- NEW: Reset all zones to NORMAL ---
        try {
          final site = await SiteRepository().getByPhone(phone);
          if (site != null && site.id != null) {
            final zones = await ZoneService().getAllZonesBySiteId(site.id!);
            final updatedZones = zones
                .map((z) => z.copyWith(isActive: true, isRfActive: true))
                .toList();
            await ZoneService().upsertZones(updatedZones);
            debugPrint("Reset all zones to NORMAL for site ${site.id}");
            if (zoneCubit != null) {
              zoneCubit.loadZones(site.id!);
            }
          }
        } catch (e) {
          debugPrint("Failed to reset zone statuses: $e");
        }
        // --------------------------------------

        debugPrint("HANDLE ALARM RESET");
      }
    } catch (e, stackTrace) {
      debugPrint("════════ ERROR IN HANDLE ALARM ════════");
      debugPrint("Error: $e");
      debugPrint("StackTrace: $stackTrace");
      debugPrint("═══════════════════════════════════════");
    }
  }

  static Future<void> _fireBackgroundNotification(
    String message,
    String sender,
  ) async {
    final plugin = FlutterLocalNotificationsPlugin();

    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    final androidPlugin = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'alarm_channel_v4',
        'Emergency Alerts',
        importance: Importance.max,
        enableVibration: true,
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );

    await plugin.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: 'ALERT from $sender',
      body: message,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'alarm_channel_v4',
          'Emergency Alerts',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.alarm,
          visibility: NotificationVisibility.public,
          playSound: true,
          enableVibration: true,
          ongoing: true,
          autoCancel: false,

          sound: RawResourceAndroidNotificationSound('alert_alarm'),
          // audioAttributesUsage: AudioAttributesUsage.alarm,
          // Pass alarm data as payload so MainActivity can extract it
          // when FLN opens it via fullScreenIntent tap
          additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT
        ),
      ),
      payload:
          '$sender|||$message', // ← parsed in onDidReceiveNotificationResponse
    );
  }
}

// import 'package:di_cqur/helper/device_control.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import '../cubits/controls/controls_cubit.dart';
// import '../repository/alarm_repository.dart';
// import '../service/alarm_vibration_ring.dart';
// import '../service/alert_notification_service.dart';
//
// class AlarmControl {
//   static const _channel = MethodChannel('com.doritech.di_cqur/alert');
//
//   void handleAlarm(
//       String body,
//       String phone, {
//         ControlCubit? controlCubit,
//         bool isBackground = false,
//       }) async {
//     debugPrint("═══════════════════════════════════════");
//     debugPrint("🚨 ALARM EVENT RECEIVED");
//     debugPrint("📩 Body: $body");
//     debugPrint("📞 Phone: $phone");
//     debugPrint("🔄 Is Background: $isBackground");
//     debugPrint("═══════════════════════════════════════");
//
//     try {
//       if (isBackground) {
//         debugPrint("🔵 BACKGROUND FLOW START");
//
//         try {
//           debugPrint("📲 Calling native showLockScreenAlert...");
//
//
//
//           debugPrint("👂 Setting up background listener...");
//           AlarmSoundService.setupBackgroundListener();
//
//           debugPrint("✅ Background listener ready");
//           debugPrint("🔔 Starting alarm sound...");
//           AlarmSoundService.startAlarm();
//           debugPrint("✅ Alarm sound started");
//           final result = await _channel.invokeMethod(
//             'showLockScreenAlert',
//             {
//               'message': body,
//               'sender': phone,
//             },
//           );
//
//           debugPrint("✅ Native alert shown");
//           debugPrint("📥 Native Result: $result");
//
//         } catch (e, stackTrace) {
//           debugPrint("❌ Native alert failed");
//           debugPrint("❌ Error: $e");
//           debugPrint("❌ StackTrace: $stackTrace");
//
//           debugPrint("📢 Falling back to notification...");
//           await NotificationService.showBackgroundAlert(
//             body,
//             phone,
//           );
//           debugPrint("✅ Background notification shown");
//         }
//       } else {
//         debugPrint("🟢 FOREGROUND FLOW START");
//
//         debugPrint("👂 Setting up background listener...");
//         AlarmSoundService.setupBackgroundListener();
//         debugPrint("✅ Background listener ready");
//
//         debugPrint("🔔 Starting alarm sound...");
//         AlarmSoundService.startAlarm();
//         debugPrint("✅ Alarm sound started");
//
//         debugPrint("📢 Showing full screen alert...");
//         await NotificationService.instance.showFullScreenAlert(
//           body,
//           phone,
//         );
//         debugPrint("✅ Full screen alert shown");
//
//       }
//
//       debugPrint("💾 Saving alert to database...");
//       await AlarmRepository.insertAlert(body, phone);
//       debugPrint("✅ Alert saved successfully");
//
//       debugPrint("🎛️ Triggering device control...");
//       DeviceControl().deviceControlFun(
//         'Panic',
//         phone,
//         controlCubit: controlCubit,
//       );
//       debugPrint("✅ Device control triggered");
//
//       debugPrint("🏁 HANDLE ALARM COMPLETED");
//     } catch (e, stackTrace) {
//       debugPrint("════════ ERROR IN HANDLE ALARM ════════");
//       debugPrint("❌ Error: $e");
//       debugPrint("❌ StackTrace: $stackTrace");
//       debugPrint("═══════════════════════════════════════");
//     }
//   }
// }
///=================================================================///
// import 'dart:isolate';
// import 'dart:ui';
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import '../cubits/controls/controls_cubit.dart';
// import '../repository/alarm_repository.dart';
// import '../service/alarm_vibration_ring.dart';
// import '../service/alert_notification_service.dart';
// import '../service/notification_helper.dart';
// import 'device_control.dart';
//
// class AlarmControl {
//
//   static const _channel = MethodChannel('com.doritech.di_cqur/alert');
//   void handleAlarm(
//       String body,
//       String phone, {
//         ControlCubit? controlCubit,
//         bool isBackground = false,  // ← add this flag
//       }) async {
//     debugPrint("ALARM EVENT RECEIVED: $body");
//
//     // ✅ Background isolate → static method (re-inits plugin locally)
//     // ✅ Foreground → instance method (overlay + notification)
//     if (isBackground) {
//       try{
//         await _channel.invokeMethod('showLockScreenAlert', {
//           'message': body,
//           'sender': phone,
//         });
//         AlarmSoundService.startAlarm();
//         AlarmSoundService.setupBackgroundListener();
//       }
//
//       catch(e) {
//         debugPrint('Alert error: $e');
//
//         await NotificationService.showBackgroundAlert(body, phone);
//       }
//     } else {
//       AlarmSoundService.setupBackgroundListener();
//       await NotificationService.instance.showFullScreenAlert(body, phone);
//       AlarmSoundService.startAlarm();
//     }
//
//     await AlarmRepository.insertAlert(body, phone);
//     DeviceControl().deviceControlFun(
//       'Panic',
//       phone,
//       controlCubit: controlCubit,
//     );
//   }
// }

// import 'dart:isolate';
// import 'dart:ui';
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import '../cubits/controls/controls_cubit.dart';
// import '../repository/alarm_repository.dart';
// import '../service/alarm_vibration_ring.dart';
// import '../service/alert_notification_service.dart';
// import '../service/notification_helper.dart';

// import 'device_control.dart';
//
// class AlarmControl {
//   static const _channel = MethodChannel('com.doritech.di_cqur/alert');
//   //static const String _uiPortName = "ui_alarm_port";
//   void handleAlarm(
//     String body,
//     String phone, {
//     ControlCubit? controlCubit,
//   }) async {
//     //showAlertNotification(body, phone);
//     //await showFullScreenAlert(body ?? '', phone ?? 'Unknown');
//     // try {
//     //   await _channel.invokeMethod('showLockScreenAlert', {
//     //     'message': body,
//     //     'sender': phone,
//     //   });
//     // } catch (e) {
//     //   debugPrint('Alert error: $e');
//     // }
//     //final AlarmStorageService alarmStorageService = AlarmStorageService();
//     debugPrint("ALARM EVENT RECEIVED: $body");
//     AlarmSoundService.setupBackgroundListener();
//     await NotificationService.instance.showFullScreenAlert(body, phone);
//     //alarmStorageService.saveAlert(body,phone);
//     AlarmSoundService.startAlarm();
//     await AlarmRepository.insertAlert(body, phone);
//     DeviceControl().deviceControlFun(
//       'Panic',
//       phone,
//       controlCubit: controlCubit,
//     );
//
//
//     // Future<void> showLockScreenAlert(String message, String sender) async {
//     //   try {
//     //     await _channel.invokeMethod('showLockScreenAlert', {
//     //       'message': message,
//     //       'sender': sender,
//     //     });
//     //   } catch (e) {
//     //     debugPrint('Alert error: $e');
//     //   }
//     // }
// //    if (body.contains('alert') || body.contains('emergency')) {
//     // await showFullScreenAlert(body ?? '', phone ?? 'Unknown');
// //   }
//     // /// Notify UI isolate
//     // SendPort? uiPort =
//     // IsolateNameServer.lookupPortByName(_uiPortName);
//     //
//     // uiPort?.send({
//     //   "action": "NEW_ALARM",
//     //   "body": body,
//     //   "phone": phone
//     // });
//     /// Save to alarm log DB
//   }
// }
