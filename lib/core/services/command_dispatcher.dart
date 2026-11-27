import 'dart:async';

import 'package:di_cqur/core/constants/app_constants.dart';
import 'package:di_cqur/core/helper/panel_user_detector.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/send_command_service.dart';
import 'package:di_cqur/core/services/sim_sms_service.dart';
import 'package:di_cqur/core/utils/sms_detector.dart';
import 'package:di_cqur/core/utils/panel_status_response.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';
import 'package:di_cqur/domain/use_cases/command/enqueue_command_use_case.dart';
import 'package:di_cqur/domain/use_cases/command/watch_command_use_case.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class CommandDispatcher with WidgetsBindingObserver {
  final ICommandRepository repository;
  final EnqueueCommandUseCase enqueueCommandUseCase;
  final WatchCommandUseCase watchCommandUseCase;
  final SendCommandService sendCommandService;

  Timer? _globalTimer;
  bool _isRecovering = false;

  CommandDispatcher({
    required this.repository,
    required this.enqueueCommandUseCase,
    required this.watchCommandUseCase,
    required this.sendCommandService,
  });

  void initialize() {
    WidgetsBinding.instance.addObserver(this);
    recover();
    _checkActiveCommandsNative();
  }

  Future<void> _checkActiveCommandsNative() async {
    try {
      const platform = MethodChannel('com.doritech.di_cqur/sim_sms');
      await platform.invokeMethod('checkActiveCommands');
    } catch (_) {}
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _globalTimer?.cancel();
    _globalTimer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      recover();
    }
  }

  Future<PendingCommand> enqueueAndPump({
    required int panelId,
    required String command,
    required CommandKey commandKey,
    int? maxAttempts,
    int priority = 0,
    bool cancelExisting = true,
  }) async {
    if (cancelExisting) {
      await repository.cancelPanelCommands(panelId);
    }

    final pending = await enqueueCommandUseCase(
      panelId: panelId,
      command: command,
      commandKey: commandKey,
      maxAttempts: maxAttempts,
      priority: priority,
    );

    Future.delayed(const Duration(milliseconds: 100), () {
      pumpGlobal();
    });
    return pending;
  }

  /// Common helper to finalize command status, notify repository listeners, and pump next.
  Future<void> _finalizeCommandStatus({
    required int commandId,
    required CommandStatus status,
    int? attempt,
    int? resolvedAt,
  }) async {
    await repository.updateCommandStatus(
      id: commandId,
      status: status,
      attempt: attempt,
      resolvedAt: resolvedAt,
    );
    if (status == CommandStatus.failed) {
      unawaited(_cleanupPendingOnFailure(commandId));
    }
    repository.notifyListeners();
    pumpGlobal();
  }

  Future<void> _cleanupPendingOnFailure(int commandId) async {
    try {
      final db = await AppDatabase.instance.database;
      final res = await db.query(
        'pending_commands',
        columns: ['panel_id'],
        where: 'id = ?',
        whereArgs: [commandId],
        limit: 1,
      );
      if (res.isNotEmpty) {
        final panelId = res.first['panel_id'] as int?;
        if (panelId != null) {
          final phone = await _getPanelPhoneNo(panelId);
          if (phone != null && phone.isNotEmpty) {
            final cleanPhone = AppPreferences.normalizePhone(phone);
            await AppPreferences.clearPendingAdminUser(cleanPhone);
            await AppPreferences.clearPendingAdminUser(phone);
            await AppPreferences.setPendingPasscode(cleanPhone, '');
            await AppPreferences.setPendingPasscode(phone, '');
            debugPrint(
              '[CommandDispatcher] Cleared pending admin & passcode for $phone due to command failure',
            );
          }
        }
      }
    } catch (e) {
      debugPrint(
        '[CommandDispatcher] Error cleaning up pending on failure: $e',
      );
    }
  }

  bool _isPumping = false;

  Future<void> pumpGlobal() async {
    if (_isPumping) return;
    if (_globalTimer != null && _globalTimer!.isActive) {
      return;
    }

    _isPumping = true;
    try {
      final activeCommand = await repository.getGlobalActiveCommand();
      if (activeCommand == null) return;
      if (activeCommand.status == CommandStatus.waiting) {
        await _resumeWaitingCommand(activeCommand);
      } else if (activeCommand.status == CommandStatus.queued) {
        await _dispatchAttempt(activeCommand);
      }
    } finally {
      _isPumping = false;
    }
  }

  Future<void> _dispatchAttempt(PendingCommand command) async {
    final panelId = command.panelId;
    final nextAttempt = command.attempt + 1;

    if (nextAttempt > command.maxAttempts) {
      debugPrint(
        '[CommandDispatcher] Max attempts exceeded ($nextAttempt > ${command.maxAttempts}) for cmdId=${command.id}',
      );
      await _finalizeCommandStatus(
        commandId: command.id!,
        status: CommandStatus.failed,
        resolvedAt: DateTime.now().millisecondsSinceEpoch,
      );
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final deadline = now + AppConstants.responseTimeoutMs;
    final phoneNo = await _getPanelPhoneNo(panelId);
    if (phoneNo == null || phoneNo.isEmpty) {
      debugPrint('[CommandDispatcher] Site not found for panelId=$panelId');
      await _finalizeCommandStatus(
        commandId: command.id!,
        status: CommandStatus.failed,
        resolvedAt: now,
      );
      return;
    }
    debugPrint(
      '[CommandDispatcher] Sending cmd="${command.command}" to panelId=$panelId phone=$phoneNo (Attempt $nextAttempt/${command.maxAttempts})',
    );
    final updated = await repository.updateCommandStatus(
      id: command.id!,
      status: CommandStatus.waiting,
      attempt: nextAttempt,
      lastSentAt: now,
      deadlineAt: deadline,
    );

    if (!updated) return;
    repository.notifyListeners();

    try {
      final result = await sendCommandService.send(
        phoneNo: phoneNo,
        rawCommand: command.command,
      );

      if (!result.success) {
        debugPrint(
          '[CommandDispatcher] Send failed on attempt $nextAttempt: ${result.error}',
        );
        if (nextAttempt >= command.maxAttempts) {
          await _finalizeCommandStatus(
            commandId: command.id!,
            status: CommandStatus.failed,
            resolvedAt: now,
          );
        } else {
          await Future.delayed(const Duration(milliseconds: 1000));
          await _finalizeCommandStatus(
            commandId: command.id!,
            status: CommandStatus.queued,
            attempt: nextAttempt,
          );
        }
        return;
      }

      final retryMonitoringStarted = await SimSmsService.scheduleCommandTimeout(
        commandId: command.id!,
        panelId: panelId,
        deadlineAt: deadline,
      );
      if (!retryMonitoringStarted) {
        debugPrint(
          '[CommandDispatcher] Native retry monitoring did not start for commandId=${command.id}',
        );
      }

      // Native alarm (CommandRetryService) will handle the timeout and call onNativeResolved.
    } catch (e) {
      debugPrint(
        '[CommandDispatcher] Error sending SMS on attempt $nextAttempt: $e',
      );
      if (nextAttempt >= command.maxAttempts) {
        await _finalizeCommandStatus(
          commandId: command.id!,
          status: CommandStatus.failed,
          resolvedAt: now,
        );
      } else {
        await Future.delayed(const Duration(milliseconds: 1000));
        await _finalizeCommandStatus(
          commandId: command.id!,
          status: CommandStatus.queued,
          attempt: nextAttempt,
        );
      }
    }
  }

  bool _isTimeoutRunning = false;

  Future<void> _onTimeout(int commandId, int expectedAttempt) async {
    if (_isTimeoutRunning) return;
    _isTimeoutRunning = true;
    try {
      _globalTimer?.cancel();
      _globalTimer = null;

      final db = await AppDatabase.instance.database;
      final res = await db.query(
        'pending_commands',
        where: 'id = ?',
        whereArgs: [commandId],
        limit: 1,
      );

      if (res.isEmpty) {
        pumpGlobal();
        return;
      }

      final cmd = PendingCommand(
        id: res.first['id'] as int,
        panelId: res.first['panel_id'] as int,
        command: res.first['command'] as String,
        commandKey: CommandKey.fromDbString(res.first['command_key'] as String),
        status: CommandStatus.fromDbString(res.first['status'] as String),
        attempt: res.first['attempt'] as int? ?? 0,
        maxAttempts: res.first['max_attempts'] as int? ?? 3,
        priority: res.first['priority'] as int? ?? 0,
        createdAt: res.first['created_at'] as int,
      );

      if (cmd.status != CommandStatus.waiting) {
        pumpGlobal();
        return;
      }

      if (cmd.attempt != expectedAttempt) {
        debugPrint(
          '[CommandDispatcher] Ignoring timeout for cmdId=${cmd.id} because expectedAttempt=$expectedAttempt but current=${cmd.attempt}',
        );
        return;
      }

      debugPrint(
        '[CommandDispatcher] Timeout for cmdId=${cmd.id} (Attempt ${cmd.attempt}/${cmd.maxAttempts})',
      );

      if (cmd.attempt < cmd.maxAttempts) {
        await _finalizeCommandStatus(
          commandId: cmd.id!,
          status: CommandStatus.queued,
          attempt: cmd.attempt,
        );
      } else {
        await _finalizeCommandStatus(
          commandId: cmd.id!,
          status: CommandStatus.failed,
          resolvedAt: DateTime.now().millisecondsSinceEpoch,
        );
      }
    } finally {
      _isTimeoutRunning = false;
    }
  }

  Future<void> _resumeWaitingCommand(PendingCommand command) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final deadline = command.deadlineAt ?? now;

    if (now >= deadline) {
      await _onTimeout(command.id!, command.attempt);
    } else {
      final retryMonitoringStarted = await SimSmsService.scheduleCommandTimeout(
        commandId: command.id!,
        panelId: command.panelId,
        deadlineAt: deadline,
      );
      if (!retryMonitoringStarted) {
        debugPrint(
          '[CommandDispatcher] Native retry monitoring did not resume for commandId=${command.id}',
        );
      }
    }
  }

  Future<bool> handleIncomingSms({
    required String senderPhone,
    required String rawSms,
    required SmsCategory category,
    Map<String, dynamic>? parsedData,
  }) async {
    final normalizedSender = AppPreferences.normalizePhone(senderPhone);
    final panelId = await _findPanelIdByPhone(normalizedSender);

    if (panelId == null) return false;
    final activeCommand = await repository.getGlobalActiveCommand();
    if (activeCommand == null ||
        activeCommand.panelId != panelId ||
        activeCommand.status != CommandStatus.waiting) {
      return false;
    }

    final isMatch = _matchesResponse(
      commandKey: activeCommand.commandKey,
      category: category,
      rawSms: rawSms,
      parsedData: parsedData,
    );

    if (!isMatch) {
      debugPrint(
        '[CommandDispatcher] SMS received from $senderPhone but did not match commandKey=${activeCommand.commandKey.toDbString()}',
      );
      return false;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final resolved = await repository.updateCommandStatus(
      id: activeCommand.id!,
      status: CommandStatus.success,
      resolvedAt: now,
      expectedCurrentStatus: CommandStatus.waiting,
    );

    if (resolved) {
      debugPrint(
        '[CommandDispatcher] Command ${activeCommand.id} SUCCESS matched for panelId=$panelId!',
      );
      await SimSmsService.cancelCommandTimeout(panelId);
      await SimSmsService.cancelCommandNotification(activeCommand.id!);
      _globalTimer?.cancel();
      _globalTimer = null;
      repository.notifyListeners();
      pumpGlobal();
      return true;
    }
    return false;
  }

  bool _matchesResponse({
    required CommandKey commandKey,
    required SmsCategory category,
    required String rawSms,
    Map<String, dynamic>? parsedData,
  }) {
    final cleanUpper = rawSms.toUpperCase();

    switch (commandKey) {
      case CommandKey.arm:
        if (category == SmsCategory.systemStatus && parsedData != null) {
          return parsedData['isArmed'] == true;
        }
        if (RegExp(r'\bDISARMED\b').hasMatch(cleanUpper)) return false;
        return RegExp(r'\bARMED\b').hasMatch(cleanUpper) ||
            RegExp(r'\bMODE\s*1\b').hasMatch(cleanUpper) ||
            RegExp(
              r'\bARM\s+(?:OK|SUCCESS|ACCEPTED|DONE)\b',
            ).hasMatch(cleanUpper) ||
            _hasGenericPositiveAcknowledgement(cleanUpper);

      case CommandKey.disarm:
        if (category == SmsCategory.systemStatus && parsedData != null) {
          return parsedData['isArmed'] != true;
        }
        if (RegExp(r'\bARMED\b').hasMatch(cleanUpper) &&
            !RegExp(r'\bDISARMED\b').hasMatch(cleanUpper)) {
          return false;
        }
        return RegExp(r'\bDISARMED\b').hasMatch(cleanUpper) ||
            RegExp(r'\bSYSTEM\s+(?:RESET|REST)\b').hasMatch(cleanUpper) ||
            RegExp(r'\bMODE\s*0\b').hasMatch(cleanUpper) ||
            RegExp(
              r'\bDISARM\s+(?:OK|SUCCESS|ACCEPTED|DONE)\b',
            ).hasMatch(cleanUpper) ||
            _hasGenericPositiveAcknowledgement(cleanUpper);

      case CommandKey.reset:
        return category == SmsCategory.systemStatus ||
            cleanUpper.contains('RESET') ||
            cleanUpper.contains('OK') ||
            cleanUpper.contains('NORMAL');

      case CommandKey.panic:
        return category == SmsCategory.alarmEvent ||
            cleanUpper.contains('PANIC') ||
            cleanUpper.contains('EMERGENCY') ||
            cleanUpper.contains('OK');

      case CommandKey.syncTime:
        return category == SmsCategory.configurationChange ||
            cleanUpper.contains('TIME') ||
            cleanUpper.contains('OK') ||
            cleanUpper.contains('SET');

      case CommandKey.changePasscode:
        return cleanUpper.contains('PASSCODE') ||
            cleanUpper.contains('PIN') ||
            cleanUpper.contains('OK') ||
            cleanUpper.contains('SET');

      case CommandKey.healthCheck:
        return category == SmsCategory.healthStatus &&
            isPanelHealthStatusResponseMessage(rawSms);

      case CommandKey.testUsp:
        return category == SmsCategory.panelUserData ||
            cleanUpper.contains('USP') ||
            cleanUpper.contains('USER') ||
            cleanUpper.contains('%') ||
            cleanUpper.contains('OK') ||
            cleanUpper.contains('SUCCESS') ||
            isPanelUserDataMessage(rawSms);

      default:
        return cleanUpper.contains('OK') ||
            cleanUpper.contains('SUCCESS') ||
            cleanUpper.contains('SET');
    }
  }



  bool _hasGenericPositiveAcknowledgement(String body) {
    return RegExp(r'\b(?:OK|SUCCESS|ACCEPTED|DONE)\b').hasMatch(body) &&
        !RegExp(
          r'\b(?:NOT\s+OK|FAIL(?:ED)?|ERROR|DENIED|REJECTED)\b',
        ).hasMatch(body) &&
        !RegExp(r'\b(?:ARM|DISARM)\b').hasMatch(body);
  }

  Future<void> onNativeResolved(int panelId) async {
    debugPrint(
      '[CommandDispatcher] Native resolved notification for panelId=$panelId',
    );
    _globalTimer?.cancel();
    _globalTimer = null;
    repository.notifyListeners(); // Force UI update
    pumpGlobal();
  }

  Future<void> recover() async {
    if (_isRecovering) return;
    _isRecovering = true;
    try {
      final globalActive = await repository.getGlobalActiveCommand();
      if (globalActive != null) {
        if (globalActive.status == CommandStatus.waiting) {
          await _resumeWaitingCommand(globalActive);
        } else if (globalActive.status == CommandStatus.queued) {
          pumpGlobal();
        }
      } else {
        await _pumpOrphans();
      }
    } catch (e) {
      debugPrint('[CommandDispatcher] Error in recover(): $e');
    } finally {
      _isRecovering = false;
    }
  }

  Future<void> _pumpOrphans() async {
    try {
      final db = await AppDatabase.instance.database;
      final res = await db.rawQuery(
        "SELECT id FROM pending_commands WHERE status = 'queued' ORDER BY priority DESC, created_at ASC LIMIT 1",
      );
      if (res.isNotEmpty) {
        pumpGlobal();
      }
    } catch (e) {
      debugPrint(
        '[CommandDispatcher] Error pumping orphan queued commands: $e',
      );
    }
  }

  Future<int?> _findPanelIdByPhone(String normalizedPhone) async {
    final db = await AppDatabase.instance.database;
    final res = await db.query('site_master', columns: ['id', 'sim_number']);

    for (final row in res) {
      final sim = AppPreferences.normalizePhone(
        row['sim_number'] as String? ?? '',
      );

      if (sim == normalizedPhone) {
        return row['id'] as int;
      }
    }
    return null;
  }

  Future<String?> _getPanelPhoneNo(int panelId) async {
    final db = await AppDatabase.instance.database;
    final res = await db.query(
      'site_master',
      columns: ['sim_number'],
      where: 'id = ?',
      whereArgs: [panelId],
      limit: 1,
    );

    if (res.isNotEmpty) {
      return res.first['sim_number'] as String?;
    }
    return null;
  }
}
