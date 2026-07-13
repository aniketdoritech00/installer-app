import 'dart:isolate';
import 'dart:ui';

import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AlarmSoundService {
  static final AudioPlayer _player = AudioPlayer();
  static const String _portName = 'alarm_control_port';
  static bool _listenersInitialized = false;

  // Call this in your background main or telephony handler
  static void setupBackgroundListener() {
    final existing = IsolateNameServer.lookupPortByName(_portName);

    if (existing == null) {
      final port = ReceivePort();
      // Register the port so the foreground can find it
      IsolateNameServer.registerPortWithName(port.sendPort, _portName);

      port.listen((message) {
        if (message == "STOP") {
          stopAlarm();
        }
      });
    }

    _initPlayerWatchdog();
  }

  static void _initPlayerWatchdog() {
    if (_listenersInitialized) return;
    _listenersInitialized = true;

    _player.onPlayerComplete.listen((_) async {
      print("Player completed unexpectedly, restarting...");
      if (await isAlarmPlaying()) {
        await startAlarm();
      }
    });

    Future.delayed(const Duration(seconds: 1), () async {
      if (!(await isAlarmPlaying())) return;

      final state = _player.state;
      if (state != PlayerState.playing) {
        await startAlarm();
      }
    });
  }
  static Future<void> startAlarm() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool("alarm_playing", true);

    print("🚨 Alarm triggered");

    await _player.setReleaseMode(ReleaseMode.loop);

    await _player.setAudioContext(
      AudioContext(
        android: AudioContextAndroid(
          isSpeakerphoneOn: true,
          stayAwake: true,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.alarm,
          audioFocus: AndroidAudioFocus.gainTransientMayDuck,
        ),
      ),
    );

    try {
      await _player.play(
        AssetSource("alarm/alert-alarm.wav"),
      );
      print("Audio started");
    } catch (e, st) {
      print("Audio error: $e");
      print(st);
    }

    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(
        pattern: [500, 1000, 500, 1000],
        repeat: 0,
      );
    }
  }
  // static Future<void> startAlarm() async {
  //   final prefs = await SharedPreferences.getInstance();
  //   await prefs.setBool("alarm_playing", true);
  //
  //   print("🚨 Alarm triggered");
  //
  //   await _player.setReleaseMode(ReleaseMode.loop);
  //
  //   try {
  //     await _player.play(
  //       AssetSource("alarm/alert-alarm.wav"),
  //     );
  //     print("Audio started");
  //   } catch (e, st) {
  //     print("Audio error: $e");
  //     print(st);
  //   }
  //
  //   if (await Vibration.hasVibrator() ?? false) {
  //     Vibration.vibrate(
  //       pattern: [500, 1000, 500, 1000],
  //       repeat: 0,
  //     );
  //   }
  // }

  static Future<void> stopAlarm() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool("alarm_playing", false);

    print("Alarm stopped");

    await _player.stop();
    Vibration.cancel();
  }

  static void cleanup() {
    IsolateNameServer.removePortNameMapping(_portName);
  }

  static Future<bool> isAlarmPlaying() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool("alarm_playing") ?? false;
  }
}



// import 'dart:isolate';
// import 'dart:ui';
//
// import 'package:audioplayers/audioplayers.dart';
// import 'package:vibration/vibration.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// class AlarmSoundService {
//
//   static final AudioPlayer _player = AudioPlayer();
//   static const String _portName = 'alarm_control_port';
//
//   // Call this in your background main or telephony handler
//   static void setupBackgroundListener() {
//     final existing = IsolateNameServer.lookupPortByName(_portName);
//
//     if (existing != null) return;
//     final port = ReceivePort();
//     // Register the port so the foreground can find it
//     IsolateNameServer.registerPortWithName(port.sendPort, _portName);
//
//     port.listen((message) {
//       if (message == "STOP") {
//         stopAlarm();
//       }
//     });
//   }
//   _player.onPlayerComplete.listen((_) async {
//   print("Player completed unexpectedly, restarting...");
//   await startAlarm();
//   });
//   Future.delayed(Duration(seconds: 1), () async {
//   if (!(await isAlarmPlaying())) return;
//
//   final state = _player.state;
//   if (state != PlayerState.playing) {
//   await startAlarm();
//   }
//   });
//   static Future<void> startAlarm() async {
//
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool("alarm_playing", true);
//
//     print("🚨 Alarm triggered");
//
//     await _player.setReleaseMode(ReleaseMode.loop);
//
//     // await _player.play(
//     //   AssetSource("alarm/alert-alarm.wav"),
//     //   volume: 1.0,
//     // );
//     try {
//       await _player.play(
//         AssetSource("alarm/alert-alarm.wav"),
//       );
//       print("Audio started");
//     } catch (e, st) {
//       print("Audio error: $e");
//       print(st);
//     }
//     if (await Vibration.hasVibrator() ?? false) {
//       Vibration.vibrate(
//         pattern: [500, 1000, 500, 1000],
//         repeat: 0,
//       );
//     }
//   }
//
//   static Future<void> stopAlarm() async {
//
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool("alarm_playing", false);
//
//     print("Alarm stopped");
//
//     await _player.stop();
//     Vibration.cancel();
//   }
//   static void cleanup() {
//     IsolateNameServer.removePortNameMapping(_portName);
//   }
//   static Future<bool> isAlarmPlaying() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool("alarm_playing") ?? false;
//   }
// }
//
