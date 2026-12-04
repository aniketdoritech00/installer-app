import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';

part 'health_details_state.dart';

class HealthDetailsCubit extends Cubit<HealthDetailsState> {
  final DeviceStatusRepository _repository;
  final SiteRepository _siteRepository;
  final ICommandRepository? _commandRepository;

  Timer? _healthTimer;
  Timer? _zoneTimer;
  StreamSubscription? _alarmSub;
  StreamSubscription<PendingCommand?>? _healthCommandSub;
  StreamSubscription<PendingCommand?>? _zoneCommandSub;
  int? _healthCommandId;
  int? _zoneCommandId;
  DateTime? _healthRequestTime;
  DateTime? _zoneRequestTime;
  String? _phoneNo;
  int _userId = 0;

  HealthDetailsCubit({
    DeviceStatusRepository? repository,
    SiteRepository? siteRepository,
    ICommandRepository? commandRepository,
  }) : _repository = repository ?? DeviceStatusRepository(),
       _siteRepository = siteRepository ?? SiteRepository(),
       _commandRepository =
           commandRepository ??
           (sl.isRegistered<ICommandRepository>()
               ? sl<ICommandRepository>()
               : null),
       super(const HealthDetailsState());

  @override
  Future<void> close() {
    _alarmSub?.cancel();
    _healthCommandSub?.cancel();
    _zoneCommandSub?.cancel();
    _healthTimer?.cancel();
    _zoneTimer?.cancel();
    return super.close();
  }

  void _watchHealthCommand(PendingCommand command) {
    final id = command.id;
    final commandRepo = _commandRepository;
    if (id == null || commandRepo == null) return;
    _healthCommandId = id;
    _healthCommandSub?.cancel();
    _healthCommandSub = commandRepo.watchCommand(id).listen((
      updatedCommand,
    ) async {
      if (updatedCommand == null ||
          updatedCommand.id != _healthCommandId ||
          !updatedCommand.status.isTerminal) {
        return;
      }

      _healthTimer?.cancel();
      _healthTimer = null;
      _healthCommandId = null;
      _healthRequestTime = null;
      final phone = _phoneNo;
      if (phone != null) {
        final normalized = AppPreferences.normalizePhone(phone);
        await AppPreferences.put('health_req_start_$normalized', 0);
        await AppPreferences.put('health_req_response_$normalized', false);
      }
      if (!isClosed) {
        emit(state.copyWith(isHealthLoading: false, remainingHealthSeconds: 0));
      }
      _healthCommandSub?.cancel();
      _healthCommandSub = null;
    });
  }

  void _watchZoneCommand(PendingCommand command) {
    final id = command.id;
    final commandRepo = _commandRepository;
    if (id == null || commandRepo == null) return;
    _zoneCommandId = id;
    _zoneCommandSub?.cancel();
    _zoneCommandSub = commandRepo.watchCommand(id).listen((
      updatedCommand,
    ) async {
      if (updatedCommand == null ||
          updatedCommand.id != _zoneCommandId ||
          !updatedCommand.status.isTerminal) {
        return;
      }

      _zoneTimer?.cancel();
      _zoneTimer = null;
      _zoneCommandId = null;
      _zoneRequestTime = null;
      final phone = _phoneNo;
      if (phone != null) {
        final normalized = AppPreferences.normalizePhone(phone);
        await AppPreferences.put('zone_req_start_$normalized', 0);
      }
      if (!isClosed) {
        emit(state.copyWith(isZoneLoading: false, remainingZoneSeconds: 0));
      }
      _zoneCommandSub?.cancel();
      _zoneCommandSub = null;
    });
  }

  Future<void> initialize({
    required String phoneNo,
    required DeviceStatus initialDevice,
    int userId = 0,
    String? panelType,
  }) async {
    _phoneNo = phoneNo;
    _userId = userId;

    bool? initialIsFireGuard;
    if (panelType != null && panelType.trim().isNotEmpty) {
      initialIsFireGuard = AppUtils.isFireGuard(panelType);
      AppSingleton.isFireGuard = initialIsFireGuard;
      AppUtils.deviceType(panelType);
    }

    emit(
      state.copyWith(device: initialDevice, isFireGuard: initialIsFireGuard),
    );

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
      if (site != null) {
        final siteIsFireGuard = AppUtils.isFireGuard(site.panelType);
        AppSingleton.isFireGuard = siteIsFireGuard;
        AppUtils.deviceType(site.panelType);
        emit(state.copyWith(siteId: site.id, isFireGuard: siteIsFireGuard));
        if (site.id != null) {
          try {
            await sl<ZoneCubit>().loadZones(site.id!);
          } catch (e) {
            debugPrint("[HealthDetailsCubit] Error loading zones on init: $e");
          }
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

    PendingCommand? activeHealthCommand;
    PendingCommand? activeZoneCommand;
    final commandRepo = _commandRepository;
    final siteId = state.siteId;
    final bool canVerifyWithRepo = commandRepo != null && siteId != null;

    if (canVerifyWithRepo) {
      try {
        final activeCommands = await commandRepo.getAllActiveCommands();
        for (final cmd in activeCommands) {
          if (cmd.panelId != siteId || !cmd.status.isActive) continue;
          if (cmd.commandKey == CommandKey.healthCheck) {
            activeHealthCommand ??= cmd;
          } else if (cmd.commandKey == CommandKey.zoneUpdate) {
            activeZoneCommand ??= cmd;
          }
        }
      } catch (e) {
        debugPrint('[HealthDetailsCubit] Error verifying active commands: $e');
      }
    }

    // 1. Restore Health Status Loader
    final int healthStartMs = await AppPreferences.get(
      'health_req_start_$normalized',
      0,
    );
    if (canVerifyWithRepo && activeHealthCommand == null) {
      _healthTimer?.cancel();
      _healthTimer = null;
      _healthCommandSub?.cancel();
      _healthCommandSub = null;
      _healthCommandId = null;
      _healthRequestTime = null;
      if (healthStartMs > 0) {
        await AppPreferences.put('health_req_start_$normalized', 0);
        await AppPreferences.put('health_req_response_$normalized', false);
      }
      if (!isClosed &&
          (state.isHealthLoading || state.remainingHealthSeconds != 0)) {
        emit(state.copyWith(isHealthLoading: false, remainingHealthSeconds: 0));
      }
    } else if (healthStartMs > 0 || activeHealthCommand != null) {
      final int effectiveStartMs = healthStartMs > 0
          ? healthStartMs
          : activeHealthCommand!.createdAt;
      final requestTime = DateTime.fromMillisecondsSinceEpoch(effectiveStartMs);
      final latestStatus = state.device;
      if (healthStartMs > 0 &&
          latestStatus != null &&
          _isHealthStatusAfterRequest(latestStatus, requestTime)) {
        _healthTimer?.cancel();
        _healthRequestTime = null;
        await AppPreferences.put('health_req_start_$normalized', 0);
        await AppPreferences.put('health_req_response_$normalized', false);
        if (!isClosed) {
          emit(
            state.copyWith(isHealthLoading: false, remainingHealthSeconds: 0),
          );
        }
      } else {
        final int elapsed =
            (DateTime.now().millisecondsSinceEpoch - effectiveStartMs) ~/ 1000;
        if (elapsed < totalTimeout) {
          final remaining = totalTimeout - elapsed;
          _healthRequestTime = requestTime;
          _startHealthCountdown(remaining);
          if (activeHealthCommand != null) {
            _watchHealthCommand(activeHealthCommand);
          }
        } else {
          _healthTimer?.cancel();
          _healthRequestTime = null;
          await AppPreferences.put('health_req_start_$normalized', 0);
          await AppPreferences.put('health_req_response_$normalized', false);
          if (!isClosed && state.isHealthLoading) {
            emit(
              state.copyWith(isHealthLoading: false, remainingHealthSeconds: 0),
            );
          }
        }
      }
    }

    // 2. Restore Zone Sync Loader
    final int zoneStartMs = await AppPreferences.get(
      'zone_req_start_$normalized',
      0,
    );
    if (canVerifyWithRepo && activeZoneCommand == null) {
      _zoneTimer?.cancel();
      _zoneTimer = null;
      _zoneCommandSub?.cancel();
      _zoneCommandSub = null;
      _zoneCommandId = null;
      _zoneRequestTime = null;
      if (zoneStartMs > 0) {
        await AppPreferences.put('zone_req_start_$normalized', 0);
      }
      if (!isClosed &&
          (state.isZoneLoading || state.remainingZoneSeconds != 0)) {
        emit(state.copyWith(isZoneLoading: false, remainingZoneSeconds: 0));
      }
    } else if (zoneStartMs > 0 || activeZoneCommand != null) {
      final int effectiveZoneStartMs = zoneStartMs > 0
          ? zoneStartMs
          : activeZoneCommand!.createdAt;
      final int elapsed =
          (DateTime.now().millisecondsSinceEpoch - effectiveZoneStartMs) ~/
          1000;
      if (elapsed < totalTimeout) {
        final remaining = totalTimeout - elapsed;
        _zoneRequestTime = DateTime.fromMillisecondsSinceEpoch(
          effectiveZoneStartMs,
        );
        _startZoneCountdown(remaining);
        if (activeZoneCommand != null) {
          _watchZoneCommand(activeZoneCommand);
        }
      } else {
        _zoneTimer?.cancel();
        _zoneRequestTime = null;
        await AppPreferences.put('zone_req_start_$normalized', 0);
        if (!isClosed && state.isZoneLoading) {
          emit(
            state.copyWith(isZoneLoading: false, remainingZoneSeconds: 0),
          );
        }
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
        _healthRequestTime = null;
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
      } else {
        _watchHealthCommand(command);
      }
    } catch (error) {
      debugPrint('[HealthDetailsCubit] Health check error: $error');
      _healthTimer?.cancel();
      _healthRequestTime = null;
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
    if (isClosed) return;
    emit(
      state.copyWith(
        isHealthLoading: true,
        remainingHealthSeconds: startSeconds,
        clearError: true,
        clearSuccess: true,
      ),
    );

    _healthTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_phoneNo == null || isClosed) {
        timer.cancel();
        return;
      }
      final normalized = AppPreferences.normalizePhone(_phoneNo!);

      if (state.remainingHealthSeconds <= 1) {
        timer.cancel();
        _healthRequestTime = null;
        await AppPreferences.put('health_req_start_$normalized', 0);
        await AppPreferences.put('health_req_response_$normalized', false);
        if (!isClosed && state.isHealthLoading) {
          emit(
            state.copyWith(
              isHealthLoading: false,
              remainingHealthSeconds: 0,
              actionError:
                  'Health Update Failed: No response within ${AppConstants.getTotalTimeoutSeconds()} seconds.',
            ),
          );
        }
      } else if (!isClosed) {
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
        _zoneRequestTime = null;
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
      } else {
        _watchZoneCommand(command);
      }
    } catch (error) {
      debugPrint('[HealthDetailsCubit] Zone fetch error: $error');
      _zoneTimer?.cancel();
      _zoneRequestTime = null;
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

    if (state.isHealthLoading) {
      final hasConfirmedResponse = await AppPreferences.get(
        'health_req_response_$cleanedTarget',
        false,
      );
      final isFreshHealthStatus =
          _healthRequestTime == null ||
          _isHealthStatusAfterRequest(updatedDevice, _healthRequestTime!);

      if (hasConfirmedResponse != true && !isFreshHealthStatus) {
        emit(state.copyWith(device: updatedDevice));
        return;
      }

      _healthTimer?.cancel();
      _healthRequestTime = null;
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
        !receivedAt.isBefore(requestTime);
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
