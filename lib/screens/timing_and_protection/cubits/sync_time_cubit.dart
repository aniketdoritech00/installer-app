import 'package:di_cqur/core/helper/alarm_time_mismatch_notifier.dart';
import 'package:di_cqur/core/services/trusted_clock_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/repositories/time_sync_repository.dart';
import 'package:di_cqur/screens/sync_time/models/sync_time_data.dart';

part 'sync_time_state.dart';

class SyncTimeCubit extends Cubit<SyncTimeState> {
  final Map<String, Timer?> _timers = {};
  final TimeSyncRepository _timeSyncRepository;
  Timer? _clockTimer;

  SyncTimeCubit({TimeSyncRepository? timeSyncRepository})
      : _timeSyncRepository = timeSyncRepository ?? TimeSyncRepository(),
        super(SyncTimeState.initial()) {
    loadTrustedTime();
  }

  void startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed) return;
      emit(state.copyWith(currentTime: DateTime.now()));
    });
  }

  void stopClock() {
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  Future<void> onResumed(String simNumber) async {
    debugPrint(
      "🚀 [SyncTimeCubit] Resumed - Refreshing trusted time and status",
    );
    await loadTrustedTime();
    await loadLastSyncData(simNumber);
    await checkStatus(simNumber, ConfigType.time);
  }

  Future<void> loadTrustedTime() async {
    try {
      final result = await _timeSyncRepository.getCurrentTrustedTime();
      emit(state.copyWith(trustedTimeResult: result));
    } catch (e) {
      debugPrint('Failed to load trusted time: $e');
    }
  }

  Future<void> synchronizeNtpTime() async {
    emit(state.copyWith(isSyncingNtp: true, ntpError: null));
    try {
      final result = await _timeSyncRepository.synchronizeTime();
      emit(state.copyWith(trustedTimeResult: result, isSyncingNtp: false));
    } catch (e) {
      debugPrint('NTP sync failed: $e');
      final currentResult = await _timeSyncRepository.getCurrentTrustedTime();
      emit(
        state.copyWith(
          trustedTimeResult: currentResult,
          isSyncingNtp: false,
          ntpError: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }

  Future<bool> openDateSettings() async {
    return await _timeSyncRepository.openDateSettings();
  }

  Future<SyncTimeData?> getLastSync(String phone, ConfigType type) async {
    await AppPreferences.reload();
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';
    final value = await AppPreferences.getSyncStartTime(key);
    if (value != null && value.isNotEmpty) {
      return SyncTimeData.tryParse(value);
    }
    return null;
  }

  Future<void> syncTime(String simNumber, String payload) async {
    await sl<PanelCommandService>().syncTime(simNumber, payload);
  }

  Future<void> changePasscode(String simNumber, String newPin) async {
    await sl<PanelCommandService>().changePasscode(simNumber, newPin);
  }

  Future<void> loadLastSyncData(String simNumber) async {
    try {
      await AppPreferences.reload();
      final value = await AppPreferences.getSyncTime(simNumber);
      final normalized = AppPreferences.normalizePhone(simNumber);

      SyncTimeData? data;
      if (value.trim().isNotEmpty && value != "Not Synced") {
        data = SyncTimeData.tryParse(value);
        if (data != null) {
          safePrint('Restored Sync Time: ${data.payload}');
        } else {
          safePrint('Invalid saved sync time: $value');
        }
      }

      final newMap = Map<String, SyncTimeData?>.from(state.lastSyncDataMap);
      newMap[normalized] = data;
      emit(state.copyWith(lastSyncDataMap: newMap));
    } catch (error, stackTrace) {
      safePrint('Failed to load sync time: $error, $stackTrace');
    }
  }

  SyncTimeData createSyncData() {
    final now = state.trustedTimeResult?.trustedLocalTime ?? DateTime.now();
    return SyncTimeData(
      date: formatDate(now),
      time: formatTime(now),
      dayNumber: getDayNumber(now),
    );
  }

  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = (date.year % 100).toString().padLeft(2, '0');
    return '$day.$month.$year';
  }

  static String formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  static int getDayNumber(DateTime date) {
    return date.weekday == DateTime.sunday ? 1 : date.weekday + 1;
  }

  static String getDayName(int dayNumber) {
    const days = <String>[
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];
    if (dayNumber < 1 || dayNumber > 7) return 'Sunday';
    return days[dayNumber - 1];
  }

  Future<void> performSyncTime(String simNumber) async {
    try {
      await AlarmTimeMismatchNotifier.clearMismatch(simNumber);
      final syncData = createSyncData();
      startSync(simNumber, ConfigType.time);
      await syncTime(simNumber, syncData.payload);
      await AppPreferences.setSyncTime(simNumber, syncData.payload);
      final normalized = AppPreferences.normalizePhone(simNumber);
      final newMap = Map<String, SyncTimeData?>.from(state.lastSyncDataMap);
      newMap[normalized] = syncData;
      emit(state.copyWith(lastSyncDataMap: newMap));
    } catch (error, stackTrace) {
      safePrint('Time synchronization failed: $error');
      safePrint(stackTrace);
      rethrow;
    }
  }

  Future<void> checkStatus(String phone, ConfigType type) async {
    await AppPreferences.reload();
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';

    final result = await AppPreferences.getSyncResult(key);
    if (result == "SUCCESS") {
      syncSuccess(phone, type);
      await AppPreferences.setSyncResult(key, "");
      return;
    }

    final startTimeStr = await AppPreferences.getSyncStartTime(key);

    if (startTimeStr == null || startTimeStr.isEmpty) {
      final newStatuses = Map<String, SyncStatus>.from(state.statuses);
      newStatuses[key] = SyncStatus.initial;
      emit(state.copyWith(statuses: newStatuses));
      return;
    }

    final startTime = DateTime.tryParse(startTimeStr);
    if (startTime == null) return;

    final diff = DateTime.now().difference(startTime);
    final bool isPasscodeType =
        type == ConfigType.passcode || type == ConfigType.changePasscode;
    final int totalTimeout = AppConstants.getTotalTimeoutSeconds(
      maxAttempts: isPasscodeType ? 1 : AppConstants.defaultMaxAttempts,
    );

    if (diff.inSeconds < totalTimeout) {
      final remaining = totalTimeout - diff.inSeconds;
      _startTimer(normalized, type, remaining);

      final newStatuses = Map<String, SyncStatus>.from(state.statuses);
      newStatuses[key] = SyncStatus.syncing;
      emit(state.copyWith(statuses: newStatuses));
    } else {
      final newStatuses = Map<String, SyncStatus>.from(state.statuses);
      newStatuses[key] = SyncStatus.failed;
      emit(state.copyWith(statuses: newStatuses));
      AppPreferences.setSyncStartTime(key, "");
    }
  }

  void resetStatus(String phone, ConfigType type) {
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';
    final newStatuses = Map<String, SyncStatus>.from(state.statuses);
    newStatuses[key] = SyncStatus.initial;
    emit(state.copyWith(statuses: newStatuses));
  }

  void startSync(String phone, ConfigType type) {
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';
    final newStatuses = Map<String, SyncStatus>.from(state.statuses);
    newStatuses[key] = SyncStatus.syncing;
    emit(state.copyWith(statuses: newStatuses));

    final now = DateTime.now().toIso8601String();
    AppPreferences.setSyncStartTime(key, now);

    final bool isPasscodeType =
        type == ConfigType.passcode || type == ConfigType.changePasscode;
    final int totalTimeout = AppConstants.getTotalTimeoutSeconds(
      maxAttempts: isPasscodeType ? 1 : AppConstants.defaultMaxAttempts,
    );
    _startTimer(normalized, type, totalTimeout);
  }

  void syncSuccess(String phone, ConfigType type) {
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';
    debugPrint("🔥 Sync Success! Key: $key, Type: $type");
    _timers[key]?.cancel();
    _timers.remove(key);

    if (type == ConfigType.time) {
      AlarmTimeMismatchNotifier.clearMismatch(phone);
    }

    final newStatuses = Map<String, SyncStatus>.from(state.statuses);
    newStatuses[key] = SyncStatus.updated;
    emit(state.copyWith(statuses: newStatuses));

    AppPreferences.setSyncStartTime(key, "");

    Future.delayed(const Duration(seconds: 3), () {
      if (isClosed) return;
      final currentStatuses = Map<String, SyncStatus>.from(state.statuses);
      if (currentStatuses[key] == SyncStatus.updated) {
        currentStatuses[key] = SyncStatus.initial;
        emit(state.copyWith(statuses: currentStatuses));
      }
    });
  }

  void _startTimer(String normalizedPhone, ConfigType type, int seconds) {
    final key = '${normalizedPhone}_${type.name}';
    _timers[key]?.cancel();
    _timers[key] = Timer(Duration(seconds: seconds), () {
      final newStatuses = Map<String, SyncStatus>.from(state.statuses);
      newStatuses[key] = SyncStatus.failed;
      emit(state.copyWith(statuses: newStatuses));
      AppPreferences.setSyncStartTime(key, "");
    });
  }

  @override
  Future<void> close() {
    _clockTimer?.cancel();
    for (var timer in _timers.values) {
      timer?.cancel();
    }
    return super.close();
  }
}
