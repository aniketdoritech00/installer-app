part of 'sync_time_cubit.dart';

enum SyncStatus { initial, syncing, updated, failed }

class SyncTimeState {
  final Map<String, SyncStatus> statuses;
  final Map<String, SyncTimeData?> lastSyncDataMap;

  SyncTimeState({
    required this.statuses,
    required this.lastSyncDataMap,
  });

  factory SyncTimeState.initial() => SyncTimeState(
        statuses: {},
        lastSyncDataMap: {},
      );

  SyncStatus getStatus(String phone, ConfigType type) {
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';
    return statuses[key] ?? SyncStatus.initial;
  }

  SyncTimeData? getLastSyncData(String phone) {
    final normalized = AppPreferences.normalizePhone(phone);
    return lastSyncDataMap[normalized];
  }

  SyncTimeState copyWith({
    Map<String, SyncStatus>? statuses,
    Map<String, SyncTimeData?>? lastSyncDataMap,
  }) {
    return SyncTimeState(
      statuses: statuses ?? this.statuses,
      lastSyncDataMap: lastSyncDataMap ?? this.lastSyncDataMap,
    );
  }
}

