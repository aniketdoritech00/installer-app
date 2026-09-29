import 'package:di_cqur/core/services/sim_sms_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/screens/command_logs/cubits/command_log_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/settings/repositories/sim_details_repo.dart';
import 'package:permission_handler/permission_handler.dart';

/// Result returned by [SendCommandService.send].
class CommandResult {
  /// Whether the SMS was sent successfully.
  final bool success;

  /// The final formatted command string that was (or would be) sent.
  final String? sentCommand;

  /// Error message if [success] is false.
  final String? error;

  const CommandResult._({required this.success, this.sentCommand, this.error});

  factory CommandResult.ok(String sentCommand) =>
      CommandResult._(success: true, sentCommand: sentCommand);

  factory CommandResult.fail(String error) =>
      CommandResult._(success: false, error: error);
}

/// A globally injectable service that handles:
///   1. SMS protocol resolution  (None / Passcode / ID-Passcode)
///   2. Permission check
///   3. Actual SMS dispatch via [SimSmsService]
///   4. Command log entry via [CommandLogCubit]
///
/// Register once in [injection_container.dart]:
/// ```dart
/// sl.registerLazySingleton<SendCommandService>(
///   () => SendCommandService(
///     siteRepository:      sl<SiteRepository>(),
///     simDetailRepository: sl<SimDetailRepository>(),
///     commandLogCubit:     sl<CommandLogCubit>(),
///   ),
/// );
/// ```
///
/// Use anywhere in the app:
/// ```dart
/// final result = await sl<SendCommandService>().send(
///   phoneNo: site.simNumber,
///   rawCommand: 'ARM',
/// );
/// ```
class SendCommandService {
  final SiteRepository siteRepository;
  final SimDetailRepository simDetailRepository;
  final CommandLogCubit commandLogCubit;

  const SendCommandService({
    required this.siteRepository,
    required this.simDetailRepository,
    required this.commandLogCubit,
  });

  // ─── Public API ──────────────────────────────────────────────────────────────

  /// Sends [rawCommand] to the device at [phoneNo].
  ///
  /// Optionally pass [skipProtocol] = true to bypass SMS protocol formatting
  /// (used when the caller has already pre-formatted the command).
  ///
  /// Use [overrideProtocol], [overridePin], [overrideUserId] to format the
  /// command when the site is not yet stored in the DB (e.g. new site creation).
  ///
  /// [isAction] controls whether the log entry appears in the action log (true)
  /// or the info log (false).
  Future<CommandResult> send({
    required String phoneNo,
    required String rawCommand,
    bool skipProtocol = false,
    bool isAction = true,
    String? overrideProtocol,
    String? overridePin,
    String? overrideUserId,
  }) async {
    // ── 1. Permission check ───────────────────────────────────────────────────
    if (!await _hasSmsPermission()) {
      return CommandResult.fail('SMS permission not granted');
    }

    // ── 2. Resolve final command string ───────────────────────────────────────
    String finalCommand;
    if (skipProtocol) {
      finalCommand = rawCommand;
    } else if (overrideProtocol != null) {
      finalCommand = _formatWithOverride(
        command: rawCommand,
        overrideProtocol: overrideProtocol,
        overridePin: overridePin,
        overrideUserId: overrideUserId,
      );
    } else {
      final resolved = await _resolveCommand(rawCommand, phoneNo);
      if (resolved == null) {
        return CommandResult.fail('Site or SIM not found for $phoneNo');
      }
      finalCommand = resolved;
    }

    debugPrint('[SendCommandService] phoneNo=$phoneNo cmd=$finalCommand');

    // ── 3. Send SMS ───────────────────────────────────────────────────────────
    try {
      await SimSmsService.sendSms(
        phoneNumber: phoneNo,
        message: finalCommand,
        statusListener: (status) =>
            debugPrint('[SendCommandService] sms status => $status'),
      );
    } catch (e) {
      return CommandResult.fail(e.toString());
    }

    // ── 4. Log the command ────────────────────────────────────────────────────
    _logCommand(phoneNo: phoneNo, command: rawCommand, isAction: isAction);

    return CommandResult.ok(finalCommand);
  }

  // ─── Private helpers ─────────────────────────────────────────────────────────

  Future<bool> _hasSmsPermission() async {
    var sms = await Permission.sms.status;
    var phone = await Permission.phone.status;

    if (!sms.isGranted) {
      sms = await Permission.sms.request();
    }
    if (!phone.isGranted) {
      phone = await Permission.phone.request();
    }

    return sms.isGranted && phone.isGranted;
  }

  /// Resolves the final SMS string based on the site's SMS protocol mode.
  ///
  /// Protocol modes:
  ///   - `none`        → command sent as-is
  ///   - `passcode`    → `{userId}{pin} {command}`
  ///   - `id-passcode` → `{pin} {command}`
  Future<String?> _resolveCommand(String command, String phoneNo) async {
    final site = await siteRepository.getByPhone(phoneNo);
    if (site == null) {
      debugPrint('[SendCommandService] Site not found: $phoneNo');
      return null;
    }

    final mode = site.smsProtocolType.toLowerCase();
    final int pin = int.tryParse(site.panelPin) ?? 0;
    final String userId = site.panelUserID.isNotEmpty
        ? site.panelUserID.padLeft(1, '0')
        : '';

    if (mode == 'passcode') return '$userId$pin $command';
    if (mode == 'id-passcode') return '$pin $command';
    return command;
  }

  /// Builds a formatted command using caller-supplied override values.
  /// Used for new-site creation before the site is saved to the DB.
  String _formatWithOverride({
    required String command,
    required String overrideProtocol,
    String? overridePin,
    String? overrideUserId,
  }) {
    final pin = overridePin ?? '';
    final userId = (overrideUserId ?? '').padLeft(2, '0');

    if (overrideProtocol == 'Passcode') return '$userId$pin $command';
    if (overrideProtocol == 'ID-Passcode') return '$pin $command';
    return command;
  }

  void _logCommand({
    required String phoneNo,
    required String command,
    required bool isAction,
  }) {
    commandLogCubit.addLog(
      CommandLog(
        userId: 1,
        phoneNo: phoneNo,
        command: command,
        sentAt: DateTime.now().toIso8601String(),
        status: 'Send',
      ),
      isAction: isAction,
    );
  }
}
