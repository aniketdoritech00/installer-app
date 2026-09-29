part of 'sync_time_cubit.dart';

enum SyncStatus { initial, syncing, updated, failed }

class SyncTimeState {
  final Map<String, SyncStatus> statuses;

  SyncTimeState({required this.statuses});

  factory SyncTimeState.initial() => SyncTimeState(statuses: {});

  SyncStatus getStatus(String phone, ConfigType type) {
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';
    return statuses[key] ?? SyncStatus.initial;
  }

  SyncTimeState copyWith({Map<String, SyncStatus>? statuses}) {
    return SyncTimeState(statuses: statuses ?? this.statuses);
  }
}
