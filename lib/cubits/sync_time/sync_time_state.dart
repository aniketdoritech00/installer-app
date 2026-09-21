part of 'sync_time_cubit.dart';

enum SyncStatus { initial, syncing, updated, failed }

enum ConfigType { time, delay, alarmTime, passcode, protectionMode, dialSettings }

class SyncTimeState {
  // Key: "phone_configType"
  final Map<String, SyncStatus> statuses;

  SyncTimeState({required this.statuses});

  factory SyncTimeState.initial() => SyncTimeState(statuses: {});

  SyncTimeState copyWith({Map<String, SyncStatus>? statuses}) {
    return SyncTimeState(statuses: statuses ?? this.statuses);
  }

  SyncStatus getStatus(String phone, ConfigType type) {
    final normalized = AppPreferences.normalizePhone(phone);
    return statuses['${normalized}_${type.name}'] ?? SyncStatus.initial;
  }
}
