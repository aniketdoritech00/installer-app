import 'dart:async';

import 'package:di_cqur/core/constants/app_constants.dart';
import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/panel_command_service.dart';
import 'package:di_cqur/core/utils/app_confirmation_popup.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'health_details_state.dart';

class HealthDetailsCubit extends Cubit<HealthDetailsState> {
  final DeviceStatusRepository _repository;
  final SiteRepository _siteRepository;

  Timer? _healthTimer;
  Timer? _zoneTimer;
  StreamSubscription? _alarmSub;
  DateTime? _healthRequestTime;
  DateTime? _zoneRequestTime;
  String? _phoneNo;
  int _userId = 0;

  HealthDetailsCubit({
    DeviceStatusRepository? repository,
    SiteRepository? siteRepository,
  }) : _repository = repository ?? DeviceStatusRepository(),
       _siteRepository = siteRepository ?? SiteRepository(),
       super(const HealthDetailsState());

  @override
  Future<void> close() {
    _alarmSub?.cancel();
    _healthTimer?.cancel();
    _zoneTimer?.cancel();
    return super.close();
  }

  Future<void> initialize({
    required String phoneNo,
    required DeviceStatus initialDevice,
    int userId = 0,
  }) async {
    _phoneNo = phoneNo;
    _userId = userId;

    emit(state.copyWith(device: initialDevice));

    _alarmSub?.cancel();
    _alarmSub = AlarmEventNotifier.onAlarmEvent.listen((_) async {
      debugPrint(
        "[HealthDetailsCubit] Live Alarm/Reset event received, updating Health UI...",
      );
      await refreshDeviceStatus();
    });

    try {
      final latest = await _repository.getLatestByPhone(phoneNo);
      if (latest != null) {
        emit(state.copyWith(device: latest));
      }

      final site = await _siteRepository.getByPhone(phoneNo);
      if (site != null && site.id != null) {
        emit(state.copyWith(siteId: site.id));
        try {
          await sl<ZoneCubit>().loadZones(site.id!);
        } catch (e) {
          debugPrint("[HealthDetailsCubit] Error loading zones on init: $e");
        }
      }

      await restorePendingLoaders();
    } catch (e) {
      debugPrint("[HealthDetailsCubit] Initialization error: $e");
    }
  }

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
      final requestTime = DateTime.fromMillisecondsSinceEpoch(healthStartMs);
      final latestStatus = state.device;
      final hasCompleteResponse = await AppPreferences.get(
        'health_req_response_$normalized',
        false,
      );
      if (hasCompleteResponse == true &&
          latestStatus != null &&
          _isHealthStatusAfterRequest(latestStatus, requestTime)) {
        _healthTimer?.cancel();
        _healthRequestTime = null;
        await AppPreferences.put('health_req_start_$normalized', 0);
        await AppPreferences.put('health_req_response_$normalized', false);
        emit(
          state.copyWith(
            isHealthLoading: false,
            remainingHealthSeconds: 0,
            actionSuccess: 'Health status updated successfully.',
          ),
        );
      } else {
        final int elapsed =
            (DateTime.now().millisecondsSinceEpoch - healthStartMs) ~/ 1000;
        if (elapsed < totalTimeout) {
          final remaining = totalTimeout - elapsed;
          _healthRequestTime = requestTime;
          _startHealthCountdown(remaining);
        } else {
          await AppPreferences.put('health_req_start_$normalized', 0);
          await AppPreferences.put('health_req_response_$normalized', false);
        }
      }
    }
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

  Future<void> confirmAndRefreshHealth(BuildContext context) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Get Health Status',
      message:
          'Are you sure you want to request the latest health status from the panel? This will send an SMS and wait for ${AppConstants.getTotalTimeoutSeconds()} seconds.',
      okText: 'Get Health',
      icon: Icons.sync_rounded,
    );

    if (confirmed == true && context.mounted) {
      await requestHealthStatus();
    }
  }

  Future<void> confirmAndSyncZones(BuildContext context) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Fetch Zones',
      message:
          'Are you sure you want to request the latest Zones status from the panel? This will send an SMS and wait for ${AppConstants.getTotalTimeoutSeconds()} seconds.',
      okText: 'Get Zones',
      icon: Icons.grid_view_rounded,
    );

    if (confirmed == true && context.mounted) {
      await requestZoneSync();
    }
  }

  Future<void> requestHealthStatus() async {
    if (state.isHealthLoading || _phoneNo == null) return;

    final normalized = AppPreferences.normalizePhone(_phoneNo!);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await AppPreferences.put('health_req_start_$normalized', nowMs);
    await AppPreferences.put('health_req_response_$normalized', false);

    _healthRequestTime = DateTime.fromMillisecondsSinceEpoch(nowMs);
    _startHealthCountdown(AppConstants.getTotalTimeoutSeconds());

    try {
      final command = await sl<PanelCommandService>().healthCheck(
        _phoneNo!,
        _userId,
      );
      if (command == null) {
        _healthTimer?.cancel();
        await AppPreferences.put('health_req_start_$normalized', 0);
        await AppPreferences.put('health_req_response_$normalized', false);
        if (!isClosed) {
          emit(
            state.copyWith(
              isHealthLoading: false,
              remainingHealthSeconds: 0,
              actionError: 'Unable to queue health status request.',
            ),
          );
        }
      }
    } catch (error) {
      debugPrint('[HealthDetailsCubit] Health check error: $error');
      _healthTimer?.cancel();
      await AppPreferences.put('health_req_start_$normalized', 0);
      await AppPreferences.put('health_req_response_$normalized', false);
      if (!isClosed) {
        emit(
          state.copyWith(
            isHealthLoading: false,
            remainingHealthSeconds: 0,
            actionError: 'Unable to request health status: $error',
          ),
        );
      }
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
        await AppPreferences.put('health_req_response_$normalized', false);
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

  Future<void> requestZoneSync() async {
    if (state.isZoneLoading || _phoneNo == null) return;

    final normalized = AppPreferences.normalizePhone(_phoneNo!);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await AppPreferences.put('zone_req_start_$normalized', nowMs);

    _zoneRequestTime = DateTime.fromMillisecondsSinceEpoch(nowMs);
    _startZoneCountdown(AppConstants.getTotalTimeoutSeconds());

    try {
      final command = await sl<PanelCommandService>().fetchZonesAll(
        _phoneNo!,
        'Test Label',
      );
      if (command == null) {
        _zoneTimer?.cancel();
        await AppPreferences.put('zone_req_start_$normalized', 0);
        if (!isClosed) {
          emit(
            state.copyWith(
              isZoneLoading: false,
              remainingZoneSeconds: 0,
              actionError: 'Unable to queue zone sync request.',
            ),
          );
        }
      }
    } catch (error) {
      debugPrint('[HealthDetailsCubit] Zone fetch error: $error');
      _zoneTimer?.cancel();
      await AppPreferences.put('zone_req_start_$normalized', 0);
      if (!isClosed) {
        emit(
          state.copyWith(
            isZoneLoading: false,
            remainingZoneSeconds: 0,
            actionError: 'Unable to request zone status: $error',
          ),
        );
      }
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
          state.copyWith(remainingZoneSeconds: state.remainingZoneSeconds - 1),
        );
      }
    });
  }

  Future<void> handleIncomingDeviceStatus(DeviceStatus updatedDevice) async {
    if (_phoneNo == null) return;
    final cleanedTarget = AppPreferences.normalizePhone(_phoneNo!);
    final cleanedIncoming = AppPreferences.normalizePhone(
      updatedDevice.phoneNo,
    );

    if (cleanedTarget != cleanedIncoming) return;

    final hasCompleteResponse = await AppPreferences.get(
      'health_req_response_$cleanedTarget',
      false,
    );
    if (state.isHealthLoading &&
        hasCompleteResponse == true &&
        !_isPanicStatus(updatedDevice) &&
        (_healthRequestTime == null ||
            _isHealthStatusAfterRequest(updatedDevice, _healthRequestTime!))) {
      _healthTimer?.cancel();
      await AppPreferences.put('health_req_start_$cleanedTarget', 0);
      await AppPreferences.put('health_req_response_$cleanedTarget', false);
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

    emit(state.copyWith(device: updatedDevice));
  }

  bool _isHealthStatusAfterRequest(DeviceStatus device, DateTime requestTime) {
    final receivedAt = DateTime.tryParse(device.receivedAt);
    return !_isPanicStatus(device) &&
        receivedAt != null &&
        receivedAt.isAfter(requestTime);
  }

  bool _isPanicStatus(DeviceStatus device) {
    return device.systemStatus.toUpperCase() == 'PANIC' ||
        device.wiredStatus.toUpperCase() == 'PANIC' ||
        device.rfStatus.toUpperCase() == 'PANIC' ||
        device.fireSystem.toUpperCase() == 'ALARM';
  }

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

  /// Filters device status updates from DeviceStatusCubit by phone number
  Future<void> handleDeviceStatusLoaded(List<DeviceStatus> list) async {
    if (_phoneNo == null) return;
    final cleanedTarget = AppPreferences.normalizePhone(_phoneNo!);
    final matches = list
        .where((s) => AppPreferences.normalizePhone(s.phoneNo) == cleanedTarget)
        .toList();
    if (matches.isNotEmpty) {
      matches.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
      await handleIncomingDeviceStatus(matches.first);
    }
  }

  /// Handles ZoneLoaded state from ZoneCubit
  Future<void> handleZoneLoaded(dynamic zoneState) async {
    if (zoneState is ZoneLoaded && zoneState.siteId != null) {
      await handleIncomingZoneSync(
        siteId: zoneState.siteId!,
        isFromSms: zoneState.isFromSms,
      );
    }
  }

  void clearNotification() {
    emit(state.copyWith(clearSuccess: true, clearError: true));
  }
}
