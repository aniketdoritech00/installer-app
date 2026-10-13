import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/alarm_handle.dart';
import 'package:di_cqur/core/services/alarm_vibration_ring.dart';
import 'package:di_cqur/core/services/command_dispatcher.dart';
import 'package:di_cqur/core/services/send_command_service.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:flutter/foundation.dart';

/// A globally-injectable service that delegates panel SMS commands
/// to [CommandDispatcher] for 90s auto-retry handling.
class PanelCommandService {
  final SendCommandService commandService;
  final CommandDispatcher? dispatcher;

  PanelCommandService({SendCommandService? commandService, this.dispatcher})
    : commandService = commandService ?? sl<SendCommandService>();

  // ─── Settings / Timing / Arm Commands ─────────────────────────────────────

  Future<PendingCommand?> arm(String phoneNo) =>
      _enqueue(phoneNo, 'ARM', CommandKey.arm);

  Future<PendingCommand?> disarm(String phoneNo) =>
      _enqueue(phoneNo, 'DISARM', CommandKey.disarm);

  Future<PendingCommand?> silentMode(String phoneNo, bool enable) => _enqueue(
    phoneNo,
    enable ? 'SILENT 1' : 'SILENT 0',
    CommandKey.silentMode,
  );

  Future<PendingCommand?> alertMessage(String phoneNo, String val) =>
      _enqueue(phoneNo, 'MSG $val', CommandKey.custom);

  Future<PendingCommand?> alarmTime(String phoneNo, String val) =>
      _enqueue(phoneNo, 'ALARM $val', CommandKey.alarmTime);

  Future<PendingCommand?> autoSwitch(String phoneNo, String val) =>
      _enqueue(phoneNo, 'AUTO $val', CommandKey.autoSwitch);

  Future<PendingCommand?> delayTime(String phoneNo, String val) =>
      _enqueue(phoneNo, 'DELAY $val', CommandKey.delayTime);

  Future<PendingCommand?> dialCount(String phoneNo, String val) =>
      _enqueue(phoneNo, 'RETRY $val', CommandKey.dialCount);

  Future<PendingCommand?> testRetry(String phoneNo) =>
      _enqueue(phoneNo, 'Test retry', CommandKey.dialCount);

  Future<PendingCommand?> syncTime(String phoneNo, String val) =>
      _enqueue(phoneNo, 'Time $val', CommandKey.syncTime);

  // ─── Passcode / Mode Commands ─────────────────────────────────────────────

  Future<PendingCommand?> changePasscode(String phoneNo, String val) =>
      _enqueue(phoneNo, 'PASS $val', CommandKey.changePasscode);

  Future<void> changeProtectionMode(
    String phoneNo,
    String modeValue, {
    String? overridePin,
    String? overrideUserId,
    String? overrideProtocol,
  }) async {
    final rawCommand = 'MODE $modeValue';
    if (overrideProtocol != null) {
      await commandService.send(
        phoneNo: phoneNo,
        rawCommand: rawCommand,
        overrideProtocol: overrideProtocol,
        overridePin: overridePin,
        overrideUserId: overrideUserId,
      );
    } else {
      await _enqueue(phoneNo, rawCommand, CommandKey.changeProtectionMode);
    }
  }

  // ─── Zone Commands ────────────────────────────────────────────────────────

  Future<PendingCommand?> fetchZonesAll(String phoneNo, String command) =>
      _enqueue(phoneNo, command, CommandKey.zoneUpdate);

  Future<PendingCommand?> zoneLabelUpdate(
    String zoneLabel,
    String zoneNumber,
    String phoneNo,
  ) => _enqueue(phoneNo, 'LABEL $zoneNumber,$zoneLabel', CommandKey.zoneUpdate);

  Future<PendingCommand?> zonePropertyUpdate(String phoneNo, String command) =>
      _enqueue(phoneNo, 'ZONE $command', CommandKey.zoneUpdate);

  Future<PendingCommand?> zoneDisable(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 0', CommandKey.zoneUpdate);

  Future<PendingCommand?> zoneInstant(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 1', CommandKey.zoneUpdate);

  Future<PendingCommand?> zoneDelayed(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 2', CommandKey.zoneUpdate);

  Future<PendingCommand?> fireMode(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 3', CommandKey.zoneUpdate);

  Future<PendingCommand?> autoConfig(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 4', CommandKey.zoneUpdate);

  Future<PendingCommand?> tiltSensor(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 5', CommandKey.zoneUpdate);

  Future<PendingCommand?> vibrationSensor(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 6', CommandKey.zoneUpdate);

  Future<PendingCommand?> tiltVibration(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 7', CommandKey.zoneUpdate);

  Future<PendingCommand?> switchMode(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 8', CommandKey.zoneUpdate);

  Future<PendingCommand?> hooterZone(String phoneNo, int zoneNumber) =>
      _enqueue(phoneNo, 'ZONE 9', CommandKey.hooterZone);

  // ─── Alarm / Control Commands ─────────────────────────────────────────────

  Future<PendingCommand?> healthCheck(String phoneNo, int userId) =>
      _enqueue(phoneNo, 'STATUS', CommandKey.healthCheck);

  Future<PendingCommand?> panic(String phoneNo) =>
      _enqueue(phoneNo, 'PANIC', CommandKey.panic, priority: 1, maxAttempts: 1);

  Future<PendingCommand?> alarmEmcp(String phoneNo, String zoneNumber) =>
      _enqueue(
        phoneNo,
        'Fire $zoneNumber',
        CommandKey.panic,
        priority: 1,
        maxAttempts: 1,
      );

  Future<PendingCommand?> reset(String phoneNo) async {
    try {
      await NativeAlarmService.stopActiveAlarm();
      await AlarmSoundService.stopAlarm();
    } catch (e) {
      debugPrint('[PanelCommandService] stopActiveAlarm error: $e');
    }
    return await _enqueue(
      phoneNo,
      'RESET',
      CommandKey.reset,
      priority: 1,
      maxAttempts: 1,
    );
  }

  Future<PendingCommand?> testUsp(
    String phoneNo,
    String userCode, {
    int maxAttempts = 3,
    int? panelId,
  }) => _enqueue(
    phoneNo,
    'TEST USP $userCode',
    CommandKey.testUsp,
    maxAttempts: maxAttempts,
    panelId: panelId,
  );

  Future<PendingCommand?> setAdminUser(
    String phoneNo, {
    required String name,
    required String mobileNumber,
    required bool enable,
    int maxAttempts = 3,
    int? panelId,
  }) {
    final role = enable ? 1 : 0;
    final rawCommand = 'USP 09,$name,$mobileNumber,$role,1';
    return _enqueue(
      phoneNo,
      rawCommand,
      CommandKey.testUsp,
      maxAttempts: maxAttempts,
      panelId: panelId,
    );
  }

  // ─── Internal ─────────────────────────────────────────────────────────────

  Future<PendingCommand?> _enqueue(
    String phoneNo,
    String rawCommand,
    CommandKey key, {
    int priority = 0,
    int? maxAttempts,
    int? panelId,
  }) async {
    try {
      final targetPanelId = panelId ?? await _findPanelIdByPhone(phoneNo);
      if (targetPanelId == null) {
        debugPrint('[PanelCommandService] Site not found for phoneNo=$phoneNo');
        return null;
      }

      final activeDispatcher = dispatcher ?? sl<CommandDispatcher>();
      return await activeDispatcher.enqueueAndPump(
        panelId: targetPanelId,
        command: rawCommand,
        commandKey: key,
        priority: priority,
        maxAttempts: maxAttempts,
      );
    } catch (e) {
      debugPrint('[PanelCommandService] Error enqueueing command: $e');
      return null;
    }
  }

  Future<int?> _findPanelIdByPhone(String phoneNo) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);
    final db = await AppDatabase.instance.database;
    final res = await db.query('site_master', columns: ['id', 'sim_number']);

    for (final row in res) {
      final sim = AppPreferences.normalizePhone(
        row['sim_number'] as String? ?? '',
      );

      if (sim == normalized) {
        return row['id'] as int;
      }
    }
    return null;
  }
}
