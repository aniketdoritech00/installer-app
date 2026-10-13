import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/timing_and_protection/screens/sync_time_screen.dart';

part 'sync_time_state.dart';

class SyncTimeCubit extends Cubit<SyncTimeState> {
  final Map<String, Timer?> _timers = {};

  SyncTimeCubit() : super(SyncTimeState.initial());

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
    for (var timer in _timers.values) {
      timer?.cancel();
    }
    return super.close();
  }
}
