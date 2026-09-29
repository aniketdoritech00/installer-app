import 'package:di_cqur/core/constants/app_enums.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/panel_command_service.dart';
import 'package:di_cqur/screens/dial_retry/cubit/dial_count_state.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DialCountCubit extends Cubit<DialCountState> {
  DialCountCubit() : super(const DialCountState());

  Future<void> loadSettings(String simNumber) async {
    emit(
      state.copyWith(isLoading: true, errorMessage: null, successMessage: null),
    );
    try {
      await AppPreferences.reload();
      final prefs = await SharedPreferences.getInstance();
      final savedDialCount = prefs.getInt('dial_count_$simNumber') ?? 2;
      final savedRetryCount = prefs.getInt('retry_count_$simNumber') ?? 5;

      emit(
        state.copyWith(
          dialCount: savedDialCount.clamp(0, 9),
          retryCount: savedRetryCount.clamp(0, 9),
          isLoading: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: "Failed to load dial settings",
        ),
      );
    }
  }

  void setDialCount(int value) {
    final clamped = value.clamp(0, 9);
    emit(state.copyWith(dialCount: clamped));
  }

  void incrementDialCount() {
    setDialCount(state.dialCount + 1);
  }

  void decrementDialCount() {
    setDialCount(state.dialCount - 1);
  }

  void setRetryCount(int value) {
    final clamped = value.clamp(0, 9);
    emit(state.copyWith(retryCount: clamped));
  }

  void incrementRetryCount() {
    setRetryCount(state.retryCount + 1);
  }

  void decrementRetryCount() {
    setRetryCount(state.retryCount - 1);
  }

  Future<void> saveSettings({
    required String simNumber,
    required PanelCommandService panelCommandService,
    required SyncTimeCubit syncTimeCubit,
  }) async {
    if (state.isSaving) return;

    final isSyncing =
        syncTimeCubit.state.getStatus(simNumber, ConfigType.dialSettings) ==
        SyncStatus.syncing;
    if (isSyncing) return;

    emit(
      state.copyWith(isSaving: true, errorMessage: null, successMessage: null),
    );

    try {
      syncTimeCubit.startSync(simNumber, ConfigType.dialSettings);

      await panelCommandService.dialCount(
        simNumber,
        '${state.dialCount},${state.retryCount}',
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('dial_count_$simNumber', state.dialCount);
      await prefs.setInt('retry_count_$simNumber', state.retryCount);

      emit(
        state.copyWith(
          isSaving: false,
          successMessage: "Dial command sent to panel",
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: "Failed to send dial command: $e",
        ),
      );
    }
  }
}
