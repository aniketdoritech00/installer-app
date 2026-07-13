import 'dart:isolate';
import 'dart:ui';

import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/helper/save_property_change/zone_property_change.dart';
import 'package:di_cqur/service/alert_notification_service.dart';
import 'package:di_cqur/utils/sms_detectore.dart';
import 'package:flutter/cupertino.dart';

import '../cubits/controls/controls_cubit.dart';
import '../repository/alarm_repository.dart';
import '../service/alarm_vibration_ring.dart';
import 'save_property_change/passcode_update.dart';

enum ConfigChangeType {
  systemReset,
  passcodeChanged,
  zoneLabelChanged,
  zonePropertyChanged,
  zoneMessageChanged,
  retryTimeChanged,
  dateTimeChanged,
  silentModeChanged,
  alarmTimeChanged,
  delayTimeChanged,
  unknown,
}

const Map<ConfigChangeType, String> configKeywords = {
  ConfigChangeType.systemReset: "SYSTEM RESET.",
  ConfigChangeType.passcodeChanged: "PASSCODE CHANGED",
  ConfigChangeType.zoneLabelChanged: "ZONE LABEL CHANGED",
  ConfigChangeType.zonePropertyChanged: "ZONE PROPERTY CHANGED",
  ConfigChangeType.zoneMessageChanged: "ZONE MESSAGE CHANGED",
  ConfigChangeType.retryTimeChanged: "RETRY TIME CHANGED",
  ConfigChangeType.dateTimeChanged: "DATE & TIME CHANGED",
  ConfigChangeType.silentModeChanged: "SILENT MODE CHANGED",
  ConfigChangeType.alarmTimeChanged: "DELAY TIME CHANGED",
  ConfigChangeType.delayTimeChanged: "ALARM TIME CHANGED",
};

/// Detect configuration change type from SMS body
ConfigChangeType detectConfiguration(String body) {
  final text = body.toUpperCase();

  for (final entry in configKeywords.entries) {
    if (text.contains(entry.value)) {
      return entry.key;
    }
  }

  return ConfigChangeType.unknown;
}

class ConfigurationStatusSaveHelper {
  Future<void> configurationSave(
    String body,
    String sender, {
    ControlCubit? controlCubit,
        AlarmCubit? alarmCubit,
  }) async {
    final configType = detectConfiguration(body);
    final configUpdate = ConfigurationUpdate();
print("Config type $configType");
    switch (configType) {
      case ConfigChangeType.passcodeChanged:
        await configUpdate.updatePasscode(body, sender);
        break;

      case ConfigChangeType.zoneLabelChanged:
        await configUpdate.updateZoneLabel(body, sender);
        break;

      case ConfigChangeType.zonePropertyChanged:
        await configUpdate.updateZoneProperty(body, sender);
        break;

      case ConfigChangeType.zoneMessageChanged:
        await configUpdate.updateZoneMessage(body, sender);
        break;

      case ConfigChangeType.retryTimeChanged:
        await configUpdate.updateRetryTime(body, sender);
        break;

      case ConfigChangeType.dateTimeChanged:
        await configUpdate.updateDateTime(body, sender);
        break;

      case ConfigChangeType.silentModeChanged:
        await configUpdate.updateSilentMode(body, sender);
        break;

      case ConfigChangeType.alarmTimeChanged:
        await configUpdate.updateAlarmTime(body, sender);
        break;

      case ConfigChangeType.delayTimeChanged:
        await configUpdate.updateDelayTime(body, sender);
        break;

      case ConfigChangeType.systemReset:
        debugPrint("System reset configuration message: $body");
        final id = await AlarmRepository.updateAlertAknowledgedByPhone(sender);
        await alarmCubit?.loadAlerts(id: id);

        //await NotificationService.instance.cancelAllAlerts();
        // final SendPort? sendPort =
        // IsolateNameServer.lookupPortByName(
        //   'alarm_control_port',
        // );
        // if (sendPort != null) {
        //   // This sends the signal to the background isolate where the music is actually playing
        //   sendPort.send("STOP");
        // } else {
        //   // If the port isn't found, just call the local stop as a fallback
        //   AlarmSoundService.stopAlarm();
        // }
        break;
      case ConfigChangeType.unknown:
        debugPrint("Unknown configuration message: $body");
        break;
    }

    //await flutterLocalNotificationsPlugin.cancel(1);
    //   switch (configType) {
    //     case ConfigChangeType.passcodeChanged:
    //       print("Passcode changed by $sender");
    //       PasscodeUpdate().updatePasscode(body, sender);
    //       print("Passcode changed by $sender");
    //       break;
    //
    //     case ConfigChangeType.zoneLabelChanged:
    //       print("Zone label changed by $sender");
    //       break;
    //
    //     case ConfigChangeType.zonePropertyChanged:
    //       ZonePropertyChange().zonePropertyChangeFun(
    //         body,
    //         sender,
    //         controlCubit: controlCubit,
    //       );
    //       print("Zone property changed by $sender");
    //       break;
    //
    //     case ConfigChangeType.zoneMessageChanged:
    //       print("Zone message changed by $sender");
    //       break;
    //
    //     case ConfigChangeType.retryTimeChanged:
    //       print("Retry time changed by $sender");
    //       break;
    //
    //     case ConfigChangeType.dateTimeChanged:
    //       print("Date & Time changed by $sender");
    //       break;
    //
    //     case ConfigChangeType.silentModeChanged:
    //       print("Silent mode changed by $sender");
    //       break;
    //     case ConfigChangeType.alarmTimeChanged:
    //       print("Alarm time changed by $sender");
    //       break;
    //     case ConfigChangeType.delayTimeChanged:
    //       print("Delay time changed by $sender");
    //       break;
    //
    //     case ConfigChangeType.unknown:
    //       print("Unknown configuration message: $body");
    //       break;
    //   }
  }
}
