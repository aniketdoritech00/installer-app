import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/ui/screens/commands/command_log_cubit.dart';
import 'package:di_cqur/helper/device_control.dart';
import 'package:di_cqur/helper/panelUserData.dart';
import 'package:di_cqur/helper/system_log_save_helper.dart';
import 'package:di_cqur/service/site_lookup.dart';
import 'package:di_cqur/utils/sms_detectore.dart';
import 'package:flutter/material.dart';

import '../cubits/controls/controls_cubit.dart';
import '../cubits/device_status/device_status_cubit.dart';
import '../cubits/panel_user_setting/panel_user_setting_cubit.dart';
import '../helper/alarm_save_helper.dart';
import '../helper/status_save_helper.dart';

Future<void> processIncomingSms(
  String body,
  String sender, {
  DeviceStatusCubit? cubit,
  ControlCubit? controlCubit,
  PanelUserCubit? panelUserCubit,
  AlarmCubit? alarmCubit,
  ZoneCubit? zoneCubit,
  SyncTimeCubit? syncTimeCubit,
  bool isBackground = false,
}) async {
  if (!body.contains("DIGITALS ALERT:")) return;

  final clean = body.replaceAll("DIGITALS ALERT:", "").trim();
  final type = detectSmsCategory(clean);
  print("Type of message detected: $type from $sender");

  // For NEW sites or UPDATING sites, we MUST allow configuration changes
  // even if the site is not yet enabled or present in DB.
  if (type != SmsCategory.configurationChange &&
      type != SmsCategory.panelUserData) {
    final isSiteEnabled = await SiteLookup.isSiteEnabled(sender);
    if (!isSiteEnabled) {
      print(
        "Ignoring SMS category $type from disabled or unknown site: $sender",
      );
      await controlCubit?.addCommandLogs(sender, body, "IGNORED", 1);
      return;
    }
  }

  await controlCubit?.addCommandLogs(sender, body, "Received", 1);
  print("Processing message: $clean");

  switch (type) {
    case SmsCategory.healthStatus:
      print("Save sms health called inside processIncoming sms");
      StatusSaveHelper().healthStatus(
        body,
        sender,
        cubit: cubit,
        controlCubit: controlCubit,
        zoneCubit: zoneCubit,
      );
      break;
    case SmsCategory.systemStatus:
      DeviceControl().deviceControlFun(
        clean,
        sender,
        controlCubit: controlCubit,
      );
      break;
    case SmsCategory.alarmEvent:
      AlarmControl().handleAlarm(
        clean,
        sender,
        controlCubit: controlCubit,
        isBackground: isBackground,
        alarmCubit: alarmCubit,
        zoneCubit: zoneCubit,
      );
      break;
    case SmsCategory.configurationChange:
      ConfigurationStatusSaveHelper().configurationSave(
        clean,
        sender,
        controlCubit: controlCubit,
        alarmCubit: alarmCubit,
        zoneCubit: zoneCubit,
        syncTimeCubit: syncTimeCubit,
      );
      //await AuditLogRepository().insertLog(clean);
      break;
    case SmsCategory.panelUserData:
      PanelUserData().panelUserData(
        clean,
        sender,
        panelUserCubit: panelUserCubit,
      );
      //await AuditLogRepository().insertLog(clean);
      break;

    case SmsCategory.unknown:
      debugPrint("Unknown SMS: $clean");
      break;
  }
}
