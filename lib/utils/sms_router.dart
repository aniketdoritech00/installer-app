import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/helper/device_control.dart';
import 'package:di_cqur/helper/panelUserData.dart';
import 'package:di_cqur/helper/system_log_save_helper.dart';
import 'package:di_cqur/db/db_model/command_log_model.dart' as model;
import 'package:di_cqur/repository/create_command_log.dart' as repo;
import 'package:di_cqur/service/site_lookup.dart';
import 'package:di_cqur/utils/sms_detectore.dart';
import 'package:flutter/material.dart';

import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/device_status/device_status_cubit.dart';
import 'package:di_cqur/cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'package:di_cqur/helper/alarm_save_helper.dart';
import 'package:di_cqur/helper/status_save_helper.dart';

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

  final bool isActionResponse =
      (type == SmsCategory.systemStatus ||
      type == SmsCategory.configurationChange ||
      type == SmsCategory.alarmEvent);

  // For NEW sites or UPDATING sites, we MUST allow configuration changes
  // even if the site is not yet enabled or present in DB.
  if (type != SmsCategory.configurationChange &&
      type != SmsCategory.panelUserData) {
    final isSiteEnabled = await SiteLookup.isSiteEnabled(sender);
    if (!isSiteEnabled) {
      print(
        "Ignoring SMS category $type from disabled or unknown site: $sender",
      );
      await controlCubit?.addCommandLogs(
        sender,
        body,
        "IGNORED",
        1,
        isAction: isActionResponse,
      );
      return;
    }
  }

  // Log the received message even in background
  if (controlCubit != null) {
    print("Log: Foreground SMS Logged for $sender");
    await controlCubit.addCommandLogs(
      sender,
      body,
      "Received",
      1,
      isAction: isActionResponse,
    );
  } else {
    print("Log: Background SMS Logged for $sender (Cubit was null)");
    try {
      final repo.CommandLogRepository logRepo = repo.CommandLogRepository();
      final String tableName = isActionResponse
          ? repo.CommandLogRepository.actionTable
          : repo.CommandLogRepository.commandTable;

      await logRepo.insert(
        model.CommandLog(
          userId: 1,
          phoneNo: sender,
          command: body,
          sentAt: DateTime.now().toIso8601String(),
          status: "Received",
        ),
        tableName: tableName,
      );
      print("✅ Command log saved in background for $sender in $tableName");
    } catch (e) {
      print("❌ Failed to save background command log: $e");
    }
  }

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
      await DeviceControl().deviceControlFun(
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
