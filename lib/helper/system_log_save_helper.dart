import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/helper/save_property_change/passcode_update.dart';
import 'package:flutter/material.dart';

import '../cubits/controls/controls_cubit.dart';
import '../repository/alarm_repository.dart';
import 'device_control.dart';

enum ConfigChangeType {
  reset,
  passcodeChanged,
  zoneLabelChanged,
  zonePropertyChanged,
  zoneMessageChanged,
  retryTimeChanged,
  dateTimeChanged,
  silentModeChanged,
  alarmTimeChanged,
  delayTimeChanged,
  protectionModeChanged,
  unknown,
}

const Map<ConfigChangeType, String> configKeywords = {
  ConfigChangeType.passcodeChanged: "PASSCODE CHANGED",
  ConfigChangeType.zoneLabelChanged: "LABEL:",
  ConfigChangeType.zonePropertyChanged: "ZONE PROPERTY CHANGED",
  ConfigChangeType.zoneMessageChanged: "ZONE MESSAGE CHANGED",
  ConfigChangeType.retryTimeChanged: "RETRY TIME CHANGED",
  ConfigChangeType.dateTimeChanged: "DATE & TIME",
  ConfigChangeType.silentModeChanged: "SILENT MODE CHANGED",
  ConfigChangeType.alarmTimeChanged: "ALARM TIME CHANGED",
  ConfigChangeType.delayTimeChanged: "DELAY TIME CHANGED",
  ConfigChangeType.protectionModeChanged: "PROTECTION MODE",
  ConfigChangeType.reset: "RESET",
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
    ZoneCubit? zoneCubit,
    SyncTimeCubit? syncTimeCubit,
  }) async {
    final configType = detectConfiguration(body);
    final configUpdate = ConfigurationUpdate();
    print("Config type $configType");
    switch (configType) {
      case ConfigChangeType.passcodeChanged:
        await configUpdate.updatePasscode(
          body,
          sender,
          syncTimeCubit: syncTimeCubit,
        );
        break;

      case ConfigChangeType.zoneLabelChanged:
        await configUpdate.updateZoneLabel(body, sender, zoneCubit: zoneCubit);
        break;

      case ConfigChangeType.zonePropertyChanged:
        await configUpdate.updateZoneProperty(body, sender);
        break;

      case ConfigChangeType.zoneMessageChanged:
        await configUpdate.updateZoneMessage(body, sender);
        break;

      case ConfigChangeType.retryTimeChanged:
        await configUpdate.updateRetryTime(
          body,
          sender,
          syncTimeCubit: syncTimeCubit,
        );
        break;

      case ConfigChangeType.dateTimeChanged:
        await configUpdate.updateDateTime(
          body,
          sender,
          syncTimeCubit: syncTimeCubit,
        );
        break;

      case ConfigChangeType.silentModeChanged:
        await configUpdate.updateSilentMode(
          body,
          sender,
          controlCubit: controlCubit,
        );
        break;

      case ConfigChangeType.alarmTimeChanged:
        await configUpdate.updateAlarmTime(
          body,
          sender,
          syncTimeCubit: syncTimeCubit,
        );
        break;

      case ConfigChangeType.delayTimeChanged:
        await configUpdate.updateDelayTime(
          body,
          sender,
          syncTimeCubit: syncTimeCubit,
        );
        break;

      case ConfigChangeType.protectionModeChanged:
        await configUpdate.updateProtectionMode(
          body,
          sender,
          syncTimeCubit: syncTimeCubit,
        );
        break;

      case ConfigChangeType.reset:
        debugPrint("System reset configuration message: $body");
        await DeviceControl().deviceControlFun(
          body,
          sender,
          controlCubit: controlCubit,
        );
        final id = await AlarmRepository.updateAlertAknowledgedByPhone(sender);
        await alarmCubit?.loadAlerts(id: id);
        break;
      case ConfigChangeType.unknown:
        debugPrint("Unknown configuration message: $body");
        break;
    }
  }
}
