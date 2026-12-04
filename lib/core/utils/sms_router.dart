import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/core/helper/alarm_save_helper.dart';
import 'package:di_cqur/core/helper/device_control.dart';
import 'package:di_cqur/core/helper/panel_user_data.dart';
import 'package:di_cqur/core/helper/status_save_helper.dart';
import 'package:di_cqur/core/helper/system_log_save_helper.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/command_dispatcher.dart';
import 'package:di_cqur/core/services/site_lookup.dart';
import 'package:di_cqur/core/utils/sms_detector.dart';
import 'package:di_cqur/core/utils/panel_status_response.dart';
import 'package:di_cqur/data/models/command_log_model.dart' as model;
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/command_logs/repositories/command_log_repository.dart'
    as repo;
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:material_ui/material_ui.dart';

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
  final upper = body.toUpperCase();
  final isReset = isSystemResetMessage(body);
  // Complete health reports can contain alarm text in their status fields.
  // Route the whole report through health parsing before generic alarm detection.
  final isHealthResponse = isPanelHealthStatusResponseMessage(body);
  final type = isHealthResponse
      ? SmsCategory.healthStatus
      : detectSmsCategory(body);

  if (!upper.contains("DIGITALS ALERT") &&
      !isReset &&
      type != SmsCategory.systemStatus) {
    return;
  }

  final clean = body
      .replaceAll(RegExp(r'DIGITALS\s+ALERT:?', caseSensitive: false), '')
      .trim();
  debugPrint("Type of message detected: $type from $sender");

  final bool isActionResponse =
      (type == SmsCategory.systemStatus ||
      type == SmsCategory.configurationChange ||
      type == SmsCategory.alarmEvent);

  final isSiteEnabled = await SiteLookup.isSiteEnabled(sender);
  if (!isSiteEnabled) {
    debugPrint(
      "Ignoring SMS category $type from disabled or unknown site: $sender",
    );
    return;
  }

  // Mark a health request complete only for a full DIGITALS ALERT response.
  if (isPanelHealthStatusResponseMessage(body)) {
    final normalized = AppPreferences.normalizePhone(sender);
    final requestStartedAt = await AppPreferences.get(
      'health_req_start_$normalized',
      0,
    );
    if (requestStartedAt is int && requestStartedAt > 0) {
      await AppPreferences.put('health_req_response_$normalized', true);
    }
  }

  // Only process panel responses after confirming that the sender is registered.
  try {
    await sl<CommandDispatcher>().handleIncomingSms(
      senderPhone: sender,
      rawSms: body,
      category: type,
    );
  } catch (e) {
    debugPrint("[SmsRouter] CommandDispatcher error: $e");
  }

  // Log the received message (foreground or background)
  await _logReceivedSms(
    sender: sender,
    body: body,
    isActionResponse: isActionResponse,
    controlCubit: controlCubit,
    isBackground: isBackground,
  );

  debugPrint("Processing message: $clean");

  switch (type) {
    case SmsCategory.healthStatus:
      debugPrint("Save sms health called inside processIncoming sms");
      await sl<StatusSaveHelper>().healthStatus(
        body,
        sender,
        cubit: cubit,
        controlCubit: controlCubit,
        zoneCubit: zoneCubit,
      );
      break;
    case SmsCategory.systemStatus:
      await sl<DeviceControl>().deviceControlFun(
        clean,
        sender,
        controlCubit: controlCubit,
      );
      break;
    case SmsCategory.alarmEvent:
      await sl<AlarmControl>().handleAlarm(
        body,
        sender,
        controlCubit: controlCubit,
        isBackground: isBackground,
        alarmCubit: alarmCubit,
        zoneCubit: zoneCubit,
      );
      break;
    case SmsCategory.configurationChange:
      await ConfigurationStatusSaveHelper().configurationSave(
        clean,
        sender,
        controlCubit: controlCubit,
        alarmCubit: alarmCubit,
        zoneCubit: zoneCubit,
        syncTimeCubit: syncTimeCubit,
        panelUserCubit: panelUserCubit,
      );
      break;
    case SmsCategory.panelUserData:
      await PanelUserData().panelUserData(
        clean,
        sender,
        panelUserCubit: panelUserCubit,
      );
      break;
    case SmsCategory.unknown:
      debugPrint("Unknown SMS: $clean");
      break;
  }
}

/// Logs an incoming SMS to the command log — handles both foreground (via cubit)
/// and background (direct DB write) scenarios.
Future<void> _logReceivedSms({
  required String sender,
  required String body,
  required bool isActionResponse,
  ControlCubit? controlCubit,
  required bool isBackground,
}) async {
  if (controlCubit != null) {
    debugPrint("Log: Foreground SMS Logged for $sender");
    await controlCubit.addCommandLogs(
      sender,
      body,
      "Received",
      1,
      isAction: isActionResponse,
    );
  } else {
    debugPrint("Log: Background SMS Logged for $sender (Cubit was null)");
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
      debugPrint("✅ Command log saved in background for $sender in $tableName");
    } catch (e) {
      debugPrint("❌ Failed to save background command log: $e");
    }
  }
}
