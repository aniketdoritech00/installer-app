import 'package:di_cqur/core/constants/app_constants.dart';

enum CommandKey {
  arm,
  disarm,
  reset,
  panic,
  syncTime,
  changePasscode,
  alarmTime,
  autoSwitch,
  delayTime,
  dialCount,
  healthCheck,
  zoneUpdate,
  changeProtectionMode,
  hooterZone,
  silentMode,
  testUsp,
  custom;

  String toDbString() {
    switch (this) {
      case CommandKey.arm:
        return 'arm';
      case CommandKey.disarm:
        return 'disarm';
      case CommandKey.reset:
        return 'reset';
      case CommandKey.panic:
        return 'panic';
      case CommandKey.syncTime:
        return 'sync_time';
      case CommandKey.changePasscode:
        return 'change_passcode';
      case CommandKey.alarmTime:
        return 'alarm_time';
      case CommandKey.autoSwitch:
        return 'auto_switch';
      case CommandKey.delayTime:
        return 'delay_time';
      case CommandKey.dialCount:
        return 'dial_count';
      case CommandKey.healthCheck:
        return 'health_check';
      case CommandKey.zoneUpdate:
        return 'zone_update';
      case CommandKey.changeProtectionMode:
        return 'change_protection_mode';
      case CommandKey.hooterZone:
        return 'hooter_zone';
      case CommandKey.silentMode:
        return 'silent_mode';
      case CommandKey.testUsp:
        return 'test_usp';
      case CommandKey.custom:
        return 'custom';
    }
  }

  static CommandKey fromDbString(String val) {
    switch (val.toLowerCase().trim()) {
      case 'arm':
        return CommandKey.arm;
      case 'disarm':
        return CommandKey.disarm;
      case 'reset':
        return CommandKey.reset;
      case 'panic':
        return CommandKey.panic;
      case 'sync_time':
        return CommandKey.syncTime;
      case 'change_passcode':
        return CommandKey.changePasscode;
      case 'alarm_time':
        return CommandKey.alarmTime;
      case 'auto_switch':
        return CommandKey.autoSwitch;
      case 'delay_time':
        return CommandKey.delayTime;
      case 'dial_count':
        return CommandKey.dialCount;
      case 'health_check':
        return CommandKey.healthCheck;
      case 'zone_update':
        return CommandKey.zoneUpdate;
      case 'change_protection_mode':
        return CommandKey.changeProtectionMode;
      case 'hooter_zone':
        return CommandKey.hooterZone;
      case 'silent_mode':
        return CommandKey.silentMode;
      case 'test_usp':
      case 'testusp':
        return CommandKey.testUsp;
      default:
        return CommandKey.custom;
    }
  }

  /// High priority items jump ahead of non-high priority queued items.
  bool get isHighPriority =>
      this == CommandKey.panic || this == CommandKey.reset;

  /// Passcode changes are non-idempotent over SMS; max_attempts = 1
  int get defaultMaxAttempts =>
      this == CommandKey.changePasscode ? 1 : AppConstants.defaultMaxAttempts;
}
