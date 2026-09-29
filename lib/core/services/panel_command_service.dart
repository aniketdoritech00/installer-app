import 'package:di_cqur/core/services/alarm_handle.dart';
import 'package:di_cqur/core/services/alarm_vibration_ring.dart';
import 'package:di_cqur/core/services/send_command_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';

/// A stateless, globally-injectable service that sends SMS commands to a
/// security panel on behalf of any caller in the app.
///
/// ─── Responsibilities ────────────────────────────────────────────────────────
///   • Provides a named method for every panel command (ZONE x, LABEL …).
///   • Internally delegates to [SendCommandService] for protocol resolution,
///     permission check, SMS dispatch, and command logging.
///   • Has **no Bloc / UI state** — callers manage their own loading flags.
///
/// ─── Registration ────────────────────────────────────────────────────────────
/// ```dart
/// sl.registerLazySingleton<PanelCommandService>(
///   () => PanelCommandService(commandService: sl<SendCommandService>()),
/// );
/// ```
///
/// ─── Usage (from any layer) ──────────────────────────────────────────────────
/// ```dart
/// await sl<PanelCommandService>().syncTime(phoneNo, payload);
/// await sl<PanelCommandService>().alarmTime(phoneNo, '010');
/// await sl<PanelCommandService>().healthCheck(phoneNo, userId);
/// ```
class PanelCommandService {
  final SendCommandService _commandService;

  const PanelCommandService({required SendCommandService commandService})
    : _commandService = commandService;

  // ─── Settings / Timing Commands ──────────────────────────────────────────

  Future<void> alertMessage(String phoneNo, String val) =>
      _send(phoneNo, 'MSG $val');

  Future<void> alarmTime(String phoneNo, String val) =>
      _send(phoneNo, 'ALARM $val');

  Future<void> autoSwitch(String phoneNo, String val) =>
      _send(phoneNo, 'AUTO $val');

  Future<void> delayTime(String phoneNo, String val) =>
      _send(phoneNo, 'DELAY $val');

  Future<void> dialCount(String phoneNo, String val) =>
      _send(phoneNo, 'RETRY $val');

  Future<void> syncTime(String phoneNo, String val) =>
      _send(phoneNo, 'Time $val', isAction: false);

  // ─── Passcode / Mode Commands ─────────────────────────────────────────────

  Future<void> changePasscode(String phoneNo, String val) =>
      _send(phoneNo, 'PASS $val');

  /// Sends a MODE command to the panel.
  ///
  /// When [overrideProtocol] is provided, the command is pre-formatted with the
  /// given [overridePin] and [overrideUserId] (used for new-site creation before
  /// the site is persisted to the DB).
  Future<void> changeProtectionMode(
    String phoneNo,
    String modeValue, {
    String? overridePin,
    String? overrideUserId,
    String? overrideProtocol,
  }) async {
    final rawCommand = 'MODE $modeValue';
    if (overrideProtocol != null) {
      await _commandService.send(
        phoneNo: phoneNo,
        rawCommand: rawCommand,
        overrideProtocol: overrideProtocol,
        overridePin: overridePin,
        overrideUserId: overrideUserId,
      );
    } else {
      await _send(phoneNo, rawCommand);
    }
  }

  // ─── Zone Commands ────────────────────────────────────────────────────────

  Future<void> fetchZonesAll(String phoneNo, String command) =>
      _send(phoneNo, command, isAction: false);

  Future<void> zoneLabelUpdate(
    String zoneLabel,
    String zoneNumber,
    String phoneNo,
  ) => _send(phoneNo, 'LABEL $zoneNumber,$zoneLabel');

  Future<void> zonePropertyUpdate(String phoneNo, String command) =>
      _send(phoneNo, 'ZONE $command');

  Future<void> zoneDisable(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 0');

  Future<void> zoneInstant(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 1');

  Future<void> zoneDelayed(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 2');

  Future<void> fireMode(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 3');

  Future<void> autoConfig(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 4');

  Future<void> tiltSensor(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 5');

  Future<void> vibrationSensor(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 6');

  Future<void> tiltVibration(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 7');

  Future<void> switchMode(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 8');

  Future<void> hooterZone(String phoneNo, int zoneNumber) =>
      _send(phoneNo, 'ZONE 9');

  // ─── Alarm / Control Commands ─────────────────────────────────────────────

  /// Sends a STATUS command (health-check) to the panel.
  Future<void> healthCheck(String phoneNo, int userId) =>
      _send(phoneNo, 'STATUS', isAction: false);

  /// Sends a PANIC command to the panel.
  Future<void> panic(String phoneNo) => _send(phoneNo, 'PANIC');

  Future<void> alarmEmcp(String phoneNo, String zoneNumber) =>
      _send(phoneNo, 'Fire $zoneNumber');

  /// Stops any locally active alarm, then sends a RESET command.
  Future<void> reset(String phoneNo) async {
    try {
      await NativeAlarmService.stopActiveAlarm();
      await AlarmSoundService.stopAlarm();
    } catch (e) {
      debugPrint('[PanelCommandService] stopActiveAlarm error: $e');
    }
    await _send(phoneNo, 'RESET');
  }

  // ─── Internal ─────────────────────────────────────────────────────────────

  Future<void> _send(
    String phoneNo,
    String rawCommand, {
    bool isAction = true,
  }) async {
    final result = await _commandService.send(
      phoneNo: phoneNo,
      rawCommand: rawCommand,
      isAction: isAction,
    );
    if (!result.success) {
      debugPrint(
        '[PanelCommandService] Command failed: ${result.error} '
        '(phone=$phoneNo, cmd=$rawCommand)',
      );
    }
  }
}
