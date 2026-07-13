// import 'dart:typed_data';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart'
//     as FLN;
// import 'package:flutter_local_notifications/flutter_local_notifications.dart'
//     show AndroidFlutterLocalNotificationsPlugin;
// import 'package:flutter_overlay_window/flutter_overlay_window.dart' as FOW;
// import 'package:di_cqur/constaints/app_navigation_key.dart';
// import 'package:di_cqur/views/main_screen.dart';
//
// //alarm_channel_v4
// class NotificationService {
//   NotificationService._();
//   static final NotificationService instance = NotificationService._();
//
//   static const _alertChannel = MethodChannel('com.doritech.di_cqur/alert');
//
//   final FLN.FlutterLocalNotificationsPlugin _plugin =
//       FLN.FlutterLocalNotificationsPlugin();
//   static int? activeNotificationId;
//   // ── Init ─────────────────────────────────────────────────────────────────
//   Future<void> init() async {
//     await _plugin.initialize(
//       settings: const FLN.InitializationSettings(
//         android: FLN.AndroidInitializationSettings('@mipmap/ic_launcher'),
//       ),
//       onDidReceiveNotificationResponse: (response) {
//         // Payload format: "sender|||message"
//         // When user taps the notification, open alarm tab
//         navigatorKey.currentState?.pushAndRemoveUntil(
//           MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 1)),
//           (route) => false,
//         );
//       },
//     );
//
//     final androidPlugin = _plugin
//         .resolvePlatformSpecificImplementation<
//           AndroidFlutterLocalNotificationsPlugin
//         >();
//
//     await androidPlugin?.requestFullScreenIntentPermission();
//
//     // Channel is created natively in MainActivity.ensureChannel()
//     // but create here too as safety net
//     await androidPlugin?.createNotificationChannel(
//       const FLN.AndroidNotificationChannel(
//         'alarm_channel_v4',
//         'Emergency Alerts',
//         importance: FLN.Importance.max,
//         enableVibration: true,
//         showBadge: true,
//         audioAttributesUsage: FLN.AudioAttributesUsage.alarm,
//       ),
//     );
//   }
//
//   // ── Foreground: overlay + notification via native channel ─────────────────
//   Future<void> showFullScreenAlert(String message, String sender) async {
//     // Close existing overlay
//     if (await FOW.FlutterOverlayWindow.isActive()) {
//       await FOW.FlutterOverlayWindow.closeOverlay();
//       await Future.delayed(const Duration(milliseconds: 300));
//     }
//
//     // Use native channel (works in foreground/main engine)
//     try {
//       await _alertChannel.invokeMethod('showLockScreenAlert', {
//         'message': message,
//         'sender': sender,
//       });
//     } catch (_) {
//       // Fallback to FLN if somehow channel is unavailable
//       await _showFLNNotification(message, sender);
//     }
//
//     // Show overlay
//     if (await FOW.FlutterOverlayWindow.isPermissionGranted()) {
//       await FOW.FlutterOverlayWindow.showOverlay(
//         height: FOW.WindowSize.fullCover,
//         width: FOW.WindowSize.matchParent,
//         alignment: FOW.OverlayAlignment.center,
//         flag: FOW.OverlayFlag.defaultFlag,
//         visibility: FOW.NotificationVisibility.visibilityPublic,
//         overlayTitle: 'ALERT',
//         overlayContent: message,
//         enableDrag: false,
//       );
//       await Future.delayed(const Duration(milliseconds: 500));
//       await FOW.FlutterOverlayWindow.shareData({
//         'message': message,
//         'sender': sender,
//       });
//     }
//   }
//
//   // ── Background: FLN only (self-registers on background engines) ───────────
//   static Future<void> showBackgroundAlert(String message, String sender) async {
//     final plugin = FLN.FlutterLocalNotificationsPlugin();
//     await plugin.initialize(
//       settings: const FLN.InitializationSettings(
//         android: FLN.AndroidInitializationSettings('@mipmap/ic_launcher'),
//       ),
//     );
//     await plugin
//         .resolvePlatformSpecificImplementation<
//           AndroidFlutterLocalNotificationsPlugin
//         >()
//         ?.createNotificationChannel(
//           const FLN.AndroidNotificationChannel(
//             'alarm_channel_v4',
//             'Emergency Alerts',
//             importance: FLN.Importance.max,
//             enableVibration: true,
//             playSound: true,
//             audioAttributesUsage: FLN.AudioAttributesUsage.alarm,
//           ),
//         );
//
//     await plugin.show(
//       id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
//       title: 'ALERT from $sender',
//       body: message,
//       notificationDetails: FLN.NotificationDetails(
//         android: FLN.AndroidNotificationDetails(
//           'alarm_channel_v4',
//           'Emergency Alerts',
//           importance: FLN.Importance.max,
//           priority: FLN.Priority.max,
//           fullScreenIntent: true,
//           //category: FLN.AndroidNotificationCategory.,
//           visibility: FLN.NotificationVisibility.public,
//           // playSound: true,
//           enableVibration: true,
//           ongoing: true,
//           autoCancel: false,
//
//           //sound: FLN.RawResourceAndroidNotificationSound('alert_alarm'),
//           //audioAttributesUsage: FLN.AudioAttributesUsage.alarm,
//           additionalFlags: Int32List.fromList([
//             4,
//           ]), // FLAG_INSISTENT — repeats sound
//         ),
//       ),
//       // Payload parsed by MainActivity.onNewIntent to get sender/message
//       payload: '$sender|||$message',
//     );
//   }
//
//   // ── In-app dialog ─────────────────────────────────────────────────────────
//   void showInAppPopup(BuildContext context, String message, String sender) {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => AlertDialog(
//         backgroundColor: Colors.red[900],
//         title: const Text('ALERT', style: TextStyle(color: Colors.white)),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(
//               'From: $sender',
//               style: const TextStyle(color: Colors.white70),
//             ),
//             const SizedBox(height: 8),
//             Text(message, style: const TextStyle(color: Colors.white)),
//           ],
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('DISMISS', style: TextStyle(color: Colors.white)),
//           ),
//         ],
//       ),
//     );
//   }
//
//   // ── Private FLN fallback ──────────────────────────────────────────────────
//   Future<void> _showFLNNotification(String message, String sender) async {
//     await _plugin.show(
//       id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
//       title: ' ALERT from $sender',
//       body: message,
//       notificationDetails: FLN.NotificationDetails(
//         android: FLN.AndroidNotificationDetails(
//           'alarm_channel_v4',
//           'Emergency Alerts',
//           importance: FLN.Importance.max,
//           priority: FLN.Priority.max,
//           fullScreenIntent: true,
//           category: FLN.AndroidNotificationCategory.alarm,
//           visibility: FLN.NotificationVisibility.public,
//           // playSound: true,
//           enableVibration: true,
//           ongoing: true,
//           autoCancel: false,
//
//           // sound: FLN.RawResourceAndroidNotificationSound('alert_alarm'),
//
//           //audioAttributesUsage: FLN.AudioAttributesUsage.alarm,
//         ),
//       ),
//       payload: '$sender|||$message',
//     );
//   }
//
//   // ── Cancel notification ───────────────────────────────────────────────────
//   Future<void> cancelAlert() async {
//     if (activeNotificationId != null) {
//       await _plugin.cancel(id: activeNotificationId!);
//       activeNotificationId = null;
//     }
//
//     // Also close overlay if active
//     if (await FOW.FlutterOverlayWindow.isActive()) {
//       await FOW.FlutterOverlayWindow.closeOverlay();
//     }
//   }
//
//   // Cancel all (nuclear option)
//   Future<void> cancelAllAlerts() async {
//     await _plugin.cancelAll();
//     activeNotificationId = null;
//
//     if (await FOW.FlutterOverlayWindow.isActive()) {
//       await FOW.FlutterOverlayWindow.closeOverlay();
//     }
//   }
// }
