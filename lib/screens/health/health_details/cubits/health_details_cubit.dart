import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/core/constants/app_constants.dart';
import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/panel_command_service.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';

part 'health_details_state.dart';

class HealthDetailsCubit extends Cubit<HealthDetailsState> {
  final DeviceStatusRepository _repository;
  final SiteRepository _siteRepository;

  Timer? _healthTimer;
  Timer? _zoneTimer;
  DateTime? _healthRequestTime;
  DateTime? _zoneRequestTime;
  String? _phoneNo;
  int _userId = 0;

  HealthDetailsCubit({
    DeviceStatusRepository? repository,
    SiteRepository? siteRepository,
  })  : _repository = repository ?? DeviceStatusRepository(),
        _siteRepository = siteRepository ?? SiteRepository(),
        super(const HealthDetailsState());

  @override
  Future<void> close() {
    _healthTimer?.cancel();
    _zoneTimer?.cancel();
    return super.close();
  }

  /// Initializes cubit with phone, initial device, and resolves site info
  Future<void> initialize({
    required String phoneNo,
    required DeviceStatus initialDevice,
    int userId = 0,
  }) async {
    _phoneNo = phoneNo;
    _userId = userId;

    emit(state.copyWith(device: initialDevice));

    try {
      // 1. Fetch latest device status from local DB
      final latest = await _repository.getLatestByPhone(phoneNo);
      if (latest != null) {
        emit(state.copyWith(device: latest));
      }

      // 2. Resolve Site ID for zone mapping
      final site = await _siteRepository.getByPhone(phoneNo);
      if (site != null && site.id != null) {
        emit(state.copyWith(siteId: site.id));
      }

      // 3. Restore any active countdown loaders from AppPreferences
      await restorePendingLoaders();
    } catch (e) {
      debugPrint("[HealthDetailsCubit] Initialization error: $e");
    }
  }

  /// Restores pending loading states across screen navigation if timer is still active
  Future<void> restorePendingLoaders() async {
    if (_phoneNo == null) return;
    final normalized = AppPreferences.normalizePhone(_phoneNo!);
    final totalTimeout = AppConstants.getTotalTimeoutSeconds();

    // 1. Restore Health Status Loader
    final int healthStartMs = await AppPreferences.get(
      'health_req_start_$normalized',
      0,
    );
    if (healthStartMs > 0) {
      final int elapsed =
          (DateTime.now().millisecondsSinceEpoch - healthStartMs) ~/ 1000;
      if (elapsed < totalTimeout) {
        final remaining = totalTimeout - elapsed;
        _healthRequestTime = DateTime.fromMillisecondsSinceEpoch(healthStartMs);
        _startHealthCountdown(remaining);
      } else {
        await AppPreferences.put('health_req_start_$normalized', 0);
      }
    }

    // 2. Restore Zone Sync Loader
    final int zoneStartMs = await AppPreferences.get(
      'zone_req_start_$normalized',
      0,
    );
    if (zoneStartMs > 0) {
      final int elapsed =
          (DateTime.now().millisecondsSinceEpoch - zoneStartMs) ~/ 1000;
      if (elapsed < totalTimeout) {
        final remaining = totalTimeout - elapsed;
        _zoneRequestTime = DateTime.fromMillisecondsSinceEpoch(zoneStartMs);
        _startZoneCountdown(remaining);
      } else {
        await AppPreferences.put('zone_req_start_$normalized', 0);
      }
    }
  }

  /// Request latest Health Status from panel via SMS
  Future<void> requestHealthStatus() async {
    if (state.isHealthLoading || _phoneNo == null) return;

    final normalized = AppPreferences.normalizePhone(_phoneNo!);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await AppPreferences.put('health_req_start_$normalized', nowMs);

    _healthRequestTime = DateTime.fromMillisecondsSinceEpoch(nowMs);
    _startHealthCountdown(AppConstants.getTotalTimeoutSeconds());

    try {
      sl<PanelCommandService>().healthCheck(_phoneNo!, _userId);
    } catch (error) {
      debugPrint('[HealthDetailsCubit] Health check error: $error');
      _healthTimer?.cancel();
      await AppPreferences.put('health_req_start_$normalized', 0);
      emit(
        state.copyWith(
          isHealthLoading: false,
          remainingHealthSeconds: 0,
          actionError: 'Unable to request health status: $error',
        ),
      );
    }
  }

  void _startHealthCountdown(int startSeconds) {
    _healthTimer?.cancel();
    emit(
      state.copyWith(
        isHealthLoading: true,
        remainingHealthSeconds: startSeconds,
        clearError: true,
        clearSuccess: true,
      ),
    );

    _healthTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_phoneNo == null) {
        timer.cancel();
        return;
      }
      final normalized = AppPreferences.normalizePhone(_phoneNo!);

      if (state.remainingHealthSeconds <= 1) {
        timer.cancel();
        await AppPreferences.put('health_req_start_$normalized', 0);
        if (state.isHealthLoading) {
          emit(
            state.copyWith(
              isHealthLoading: false,
              remainingHealthSeconds: 0,
              actionError:
                  'Health Update Failed: No response within ${AppConstants.getTotalTimeoutSeconds()} seconds.',
            ),
          );
        }
      } else {
        emit(
          state.copyWith(
            remainingHealthSeconds: state.remainingHealthSeconds - 1,
          ),
        );
      }
    });
  }

  /// Request all zones sync from panel via SMS
  Future<void> requestZoneSync() async {
    if (state.isZoneLoading || _phoneNo == null) return;

    final normalized = AppPreferences.normalizePhone(_phoneNo!);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await AppPreferences.put('zone_req_start_$normalized', nowMs);

    _zoneRequestTime = DateTime.fromMillisecondsSinceEpoch(nowMs);
    _startZoneCountdown(AppConstants.getTotalTimeoutSeconds());

    try {
      sl<PanelCommandService>().fetchZonesAll(_phoneNo!, 'Test Label');
    } catch (error) {
      debugPrint('[HealthDetailsCubit] Zone fetch error: $error');
      _zoneTimer?.cancel();
      await AppPreferences.put('zone_req_start_$normalized', 0);
      emit(
        state.copyWith(
          isZoneLoading: false,
          remainingZoneSeconds: 0,
          actionError: 'Unable to request zone status: $error',
        ),
      );
    }
  }

  void _startZoneCountdown(int startSeconds) {
    _zoneTimer?.cancel();
    emit(
      state.copyWith(
        isZoneLoading: true,
        remainingZoneSeconds: startSeconds,
        clearError: true,
        clearSuccess: true,
      ),
    );

    _zoneTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_phoneNo == null) {
        timer.cancel();
        return;
      }
      final normalized = AppPreferences.normalizePhone(_phoneNo!);

      if (state.remainingZoneSeconds <= 1) {
        timer.cancel();
        await AppPreferences.put('zone_req_start_$normalized', 0);
        if (state.isZoneLoading) {
          emit(
            state.copyWith(
              isZoneLoading: false,
              remainingZoneSeconds: 0,
              actionError:
                  'Sync Failed: No response from panel within ${AppConstants.getTotalTimeoutSeconds()} seconds.',
            ),
          );
        }
      } else {
        emit(
          state.copyWith(
            remainingZoneSeconds: state.remainingZoneSeconds - 1,
          ),
        );
      }
    });
  }

  /// Handles incoming device status update from DeviceStatusCubit
  Future<void> handleIncomingDeviceStatus(DeviceStatus updatedDevice) async {
    if (_phoneNo == null) return;
    final cleanedTarget = AppPreferences.normalizePhone(_phoneNo!);
    final cleanedIncoming = AppPreferences.normalizePhone(updatedDevice.phoneNo);

    if (cleanedTarget != cleanedIncoming) return;

    if (state.isHealthLoading) {
      bool isUpdated = false;
      if (_healthRequestTime != null) {
        final receivedAt = DateTime.tryParse(updatedDevice.receivedAt);
        if (receivedAt != null && receivedAt.isAfter(_healthRequestTime!)) {
          isUpdated = true;
        }
      } else {
        isUpdated = true;
      }

      if (isUpdated) {
        _healthTimer?.cancel();
        await AppPreferences.put('health_req_start_$cleanedTarget', 0);
        emit(
          state.copyWith(
            isHealthLoading: false,
            remainingHealthSeconds: 0,
            device: updatedDevice,
            actionSuccess: 'Health status updated successfully.',
          ),
        );
        return;
      }
    }

    emit(state.copyWith(device: updatedDevice));
  }

  /// Handles incoming zone sync completion from ZoneCubit
  Future<void> handleIncomingZoneSync({
    required int siteId,
    bool isFromSms = false,
  }) async {
    if (_phoneNo == null) return;
    if (state.isZoneLoading && siteId == state.siteId) {
      if (!isFromSms && _zoneRequestTime != null) {
        final lastSyncStr = await AppPreferences.get(
          "lastZoneSyncTime_$siteId",
          "",
        );
        final lastSyncTime = DateTime.tryParse(lastSyncStr.toString());
        if (lastSyncTime != null && !lastSyncTime.isAfter(_zoneRequestTime!)) {
          return;
        }
      }

      final normalized = AppPreferences.normalizePhone(_phoneNo!);
      await AppPreferences.put('zone_req_start_$normalized', 0);
      _zoneTimer?.cancel();
      emit(
        state.copyWith(
          isZoneLoading: false,
          remainingZoneSeconds: 0,
          actionSuccess: 'Zones synchronized successfully.',
        ),
      );
    }
  }

  /// Silently refreshes on app resume
  Future<void> onAppResumed() async {
    if (_phoneNo == null) return;
    try {
      final latest = await _repository.getLatestByPhone(_phoneNo!);
      if (latest != null) {
        emit(state.copyWith(device: latest));
      }
      await restorePendingLoaders();
    } catch (_) {}
  }

  /// Refreshes device status from local database (e.g. after alarm or reset)
  Future<void> refreshDeviceStatus() async {
    if (_phoneNo == null) return;
    try {
      final latest = await _repository.getLatestByPhone(_phoneNo!);
      if (latest != null) {
        emit(state.copyWith(device: latest));
      }
    } catch (e) {
      debugPrint("[HealthDetailsCubit] refreshDeviceStatus error: $e");
    }
  }

  /// Clears transient snackbar/toast messages
  void clearNotification() {
    emit(state.copyWith(clearSuccess: true, clearError: true));
  }
}
