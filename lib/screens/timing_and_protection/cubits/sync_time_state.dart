part of 'sync_time_cubit.dart';

enum SyncStatus { initial, syncing, updated, failed }

class SyncTimeState {
  final Map<String, SyncStatus> statuses;
  final Map<String, SyncTimeData?> lastSyncDataMap;
  final TrustedTimeResult? trustedTimeResult;
  final bool isSyncingNtp;
  final String? ntpError;
  final DateTime? _currentTime;

  SyncTimeState({
    required this.statuses,
    required this.lastSyncDataMap,
    this.trustedTimeResult,
    this.isSyncingNtp = false,
    this.ntpError,
    DateTime? currentTime,
  }) : _currentTime = currentTime;

  DateTime get currentTime => _currentTime ?? DateTime.now();

  factory SyncTimeState.initial() => SyncTimeState(
    statuses: {},
    lastSyncDataMap: {},
    currentTime: DateTime.now(),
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
    TrustedTimeResult? trustedTimeResult,
    bool? isSyncingNtp,
    String? ntpError,
    DateTime? currentTime,
  }) {
    return SyncTimeState(
      statuses: statuses ?? this.statuses,
      lastSyncDataMap: lastSyncDataMap ?? this.lastSyncDataMap,
      trustedTimeResult: trustedTimeResult ?? this.trustedTimeResult,
      isSyncingNtp: isSyncingNtp ?? this.isSyncingNtp,
      ntpError: ntpError,
      currentTime: currentTime ?? _currentTime,
    );
  }
}
