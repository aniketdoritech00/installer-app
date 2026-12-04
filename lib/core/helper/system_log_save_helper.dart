import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/core/helper/passcode_update.dart';
import 'package:material_ui/material_ui.dart';

import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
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
  uspChanged,
  unknown,
}

const Map<ConfigChangeType, String> configKeywords = {
  ConfigChangeType.passcodeChanged: 'PASSCODE CHANGED',
  ConfigChangeType.zoneLabelChanged: 'LABEL:',
  ConfigChangeType.zonePropertyChanged: 'ZONE PROPERTY CHANGED',
  ConfigChangeType.zoneMessageChanged: 'ZONE MESSAGE CHANGED',
  ConfigChangeType.retryTimeChanged: 'RETRY TIME CHANGED',
  ConfigChangeType.dateTimeChanged: 'DATE & TIME',
  ConfigChangeType.silentModeChanged: 'SILENT MODE CHANGED',
  ConfigChangeType.alarmTimeChanged: 'ALARM TIME CHANGED',
  ConfigChangeType.delayTimeChanged: 'DELAY TIME CHANGED',
  ConfigChangeType.protectionModeChanged: 'PROTECTION MODE',
  ConfigChangeType.uspChanged: 'USP CHANGED',
  ConfigChangeType.reset: 'RESET',
};

/// Detect configuration change type from SMS body
ConfigChangeType detectConfiguration(String body) {
  final text = body.toUpperCase();

  if (text.contains("PASSCODE CHANGED")) {
    return ConfigChangeType.passcodeChanged;
  }
  if (text.contains('LABEL:') ||
      text.contains('WIRED:') ||
      text.contains('RF:') ||
      text.contains('ZONE LABEL')) {
    return ConfigChangeType.zoneLabelChanged;
  }
  if (text.contains("ZONE PROPERTY")) {
    return ConfigChangeType.zonePropertyChanged;
  }
  if (text.contains('ZONE MESSAGE')) return ConfigChangeType.zoneMessageChanged;
  if (text.contains('RETRY TIME') ||
      text.contains('DIAL COUNT') ||
      text.contains('RETRY COUNT')) {
    return ConfigChangeType.retryTimeChanged;
  }
  if (text.contains('DATE & TIME')) return ConfigChangeType.dateTimeChanged;
  if (text.contains('SILENT MODE')) return ConfigChangeType.silentModeChanged;
  if (text.contains('ALARM TIME')) return ConfigChangeType.alarmTimeChanged;
  if (text.contains('DELAY TIME')) return ConfigChangeType.delayTimeChanged;
  if (text.contains('PROTECTION MODE')) {
    return ConfigChangeType.protectionModeChanged;
  }
  if (text.contains('USP CHANGED')) return ConfigChangeType.uspChanged;
  if (text.contains('RESET')) return ConfigChangeType.reset;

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
    PanelUserCubit? panelUserCubit,
  }) async {
    final configType = detectConfiguration(body);
    final configUpdate = ConfigurationUpdate();
    debugPrint("Config type $configType");
    switch (configType) {
      case ConfigChangeType.passcodeChanged:
        await configUpdate.updatePasscode(
          body,
          sender,
          syncTimeCubit: syncTimeCubit,
        );
        break;

      case ConfigChangeType.zoneLabelChanged:
        await configUpdate.updateZoneLabel(
          body,
          sender,
          zoneCubit: zoneCubit,
          syncTimeCubit: syncTimeCubit,
        );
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

      case ConfigChangeType.uspChanged:
        await configUpdate.updateUsp(
          body,
          sender,
          panelUserCubit: panelUserCubit,
        );
        break;

      case ConfigChangeType.reset:
        debugPrint("System reset configuration message: $body");
        await sl<DeviceControl>().deviceControlFun(
          body,
          sender,
          controlCubit: controlCubit,
        );
        final id = await AlarmRepository.updateAlertAcknowledgedByPhone(sender);
        try {
          final cubit = alarmCubit ?? sl<AlarmCubit>();
          await cubit.loadAlerts(id: id);
          sl<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
        } catch (e) {
          debugPrint(
            "Failed to reload cubits in system_log_save_helper reset: $e",
          );
        }
        break;
      case ConfigChangeType.unknown:
        debugPrint("Unknown configuration message: $body");
        break;
    }
  }
}
