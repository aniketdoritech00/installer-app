import 'package:di_cqur/utils/app_exports.dart';

part 'sync_time_state.dart';

class SyncTimeCubit extends Cubit<SyncTimeState> {
  // Key: "phone_configType"
  final Map<String, Timer?> _timers = {};

  SyncTimeCubit() : super(SyncTimeState.initial());

  Future<void> checkStatus(String phone, ConfigType type) async {
    await AppPreferences.reload();
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';

    // 1. Check if background process already finished this sync
    final result = await AppPreferences.getSyncResult(key);
    if (result == "SUCCESS") {
      syncSuccess(phone, type);
      await AppPreferences.setSyncResult(key, "");
      return;
    }

    final startTimeStr = await AppPreferences.getSyncStartTime(key);

    if (startTimeStr == null || startTimeStr.isEmpty) {
      // No active sync, reset to initial to clear old "Updated" state
      final newStatuses = Map<String, SyncStatus>.from(state.statuses);
      newStatuses[key] = SyncStatus.initial;
      emit(state.copyWith(statuses: newStatuses));
      return;
    }

    final startTime = DateTime.tryParse(startTimeStr);
    if (startTime == null) return;

    final diff = DateTime.now().difference(startTime);
    if (diff.inSeconds < 90) {
      final remaining = 90 - diff.inSeconds;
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

    _startTimer(normalized, type, 90);
  }

  void syncSuccess(String phone, ConfigType type) {
    final normalized = AppPreferences.normalizePhone(phone);
    final key = '${normalized}_${type.name}';
    print("🔥 Sync Success! Key: $key, Type: $type");
    _timers[key]?.cancel();
    _timers.remove(key);

    final newStatuses = Map<String, SyncStatus>.from(state.statuses);
    newStatuses[key] = SyncStatus.updated;
    emit(state.copyWith(statuses: newStatuses));

    AppPreferences.setSyncStartTime(key, "");

    // Revert to initial after 3 seconds so the button returns to normal state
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
    for (var timer in _timers.values) {
      timer?.cancel();
    }
    return super.close();
  }
}
