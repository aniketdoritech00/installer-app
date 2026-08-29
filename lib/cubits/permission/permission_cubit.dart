import 'dart:io';
import 'package:di_cqur/service/permission_service.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:permission_handler/permission_handler.dart';

part 'permission_state.dart';

class PermissionCubit extends Cubit<PermissionState> {
  PermissionCubit({PermissionService? service})
    : _service = service ?? PermissionService(),
      super(PermissionState.initial());

  final PermissionService _service;

  bool _isRunning = false;
  bool _waitingForSettings = false;

  final Map<Permission, int> _denialCount = {};

  Future<void> startPermissionFlow({bool fromResume = false}) async {
    if (_isRunning || isClosed) {
      return;
    }

    if (fromResume) {
      await Future.delayed(const Duration(milliseconds: 800));
    }

    if (isClosed) {
      return;
    }

    _isRunning = true;

    try {
      await _runPermissionFlow();
    } catch (e, stackTrace) {
      debugPrint('[PermissionCubit] Flow error: $e');

      debugPrintStack(stackTrace: stackTrace);

      if (!isClosed) {
        emit(
          state.copyWith(
            status: PermissionFlowStatus.error,
            errorMessage: e.toString(),
          ),
        );
      }
    } finally {
      _isRunning = false;
    }
  }

  Future<void> _runPermissionFlow() async {
    emit(state.copyWith(status: PermissionFlowStatus.checking));

    final sdk = await _service.getAndroidSdk();

    if (!await _handleRuntimePermission(
      Permission.sms,
      PermissionStep.sms,
      sdk: sdk,
    )) {
      return;
    }

    if (!await _handleRuntimePermission(
      Permission.phone,
      PermissionStep.phone,
      sdk: sdk,
    )) {
      return;
    }

    if (sdk >= 33) {
      if (!await _handleRuntimePermission(
        Permission.notification,
        PermissionStep.notification,
        sdk: sdk,
      )) {
        return;
      }
    }

    if (!await _handleBatteryPermission()) {
      return;
    }

    if (!await _handleOverlayPermission()) {
      return;
    }

    if (!await _handleFullScreenIntent(sdk)) {
      return;
    }

    emit(
      state.copyWith(
        step: PermissionStep.completed,
        status: PermissionFlowStatus.allGranted,
        clearPermission: true,
      ),
    );
  }

  Future<bool> _handleRuntimePermission(
    Permission permission,
    PermissionStep step, {
    required int sdk,
  }) async {
    emit(
      state.copyWith(
        step: step,
        currentPermission: permission,
        status: PermissionFlowStatus.checking,
      ),
    );

    var status = await _service.getStatus(permission);

    if (status.isGranted) {
      _resetDenial(permission);
      return true;
    }

    final attempts = _denialCount[permission] ?? 0;

    if (status.isPermanentlyDenied) {
      emit(
        state.copyWith(
          step: step,
          currentPermission: permission,
          status: PermissionFlowStatus.permanentlyDenied,
        ),
      );

      return false;
    }

    emit(
      state.copyWith(
        step: step,
        currentPermission: permission,
        status: PermissionFlowStatus.requesting,
      ),
    );

    status = await _service.request(permission);

    if (status.isGranted) {
      _resetDenial(permission);
      return true;
    }

    if (permission == Permission.sms &&
        sdk >= 33 &&
        await _service.isSideloaded()) {
      final rationale = await _service.shouldShowRequestRationale(
        Permission.sms,
      );

      if (attempts == 0 && !rationale) {
        _waitingForSettings = true;

        emit(
          state.copyWith(
            step: PermissionStep.sms,
            currentPermission: Permission.sms,
            status: PermissionFlowStatus.restrictedSettings,
          ),
        );

        return false;
      }
    }

    if (status.isPermanentlyDenied) {
      emit(
        state.copyWith(
          step: step,
          currentPermission: permission,
          status: PermissionFlowStatus.permanentlyDenied,
        ),
      );

      return false;
    }

    _denialCount[permission] = attempts + 1;

    emit(
      state.copyWith(
        step: step,
        currentPermission: permission,
        status: PermissionFlowStatus.rationale,
      ),
    );

    return false;
  }

  Future<bool> _handleBatteryPermission() async {
    if (await _service.isBatteryOptimizationIgnored()) {
      return true;
    }

    emit(
      state.copyWith(
        step: PermissionStep.battery,
        currentPermission: Permission.ignoreBatteryOptimizations,
        status: PermissionFlowStatus.rationale,
      ),
    );

    return false;
  }

  Future<bool> _handleOverlayPermission() async {
    if (await _service.isOverlayGranted()) {
      return true;
    }

    emit(
      state.copyWith(
        step: PermissionStep.overlay,
        currentPermission: Permission.systemAlertWindow,
        status: PermissionFlowStatus.rationale,
      ),
    );

    return false;
  }

  Future<bool> _handleFullScreenIntent(int sdk) async {
    if (!Platform.isAndroid || sdk < 34) {
      return true;
    }

    if (await _service.canUseFullScreenIntent()) {
      return true;
    }

    emit(
      state.copyWith(
        step: PermissionStep.fullScreenIntent,
        status: PermissionFlowStatus.rationale,
        clearPermission: true,
      ),
    );

    return false;
  }

  Future<void> requestCurrentPermission() async {
    if (_isRunning || isClosed) {
      return;
    }

    switch (state.step) {
      case PermissionStep.sms:
      case PermissionStep.phone:
      case PermissionStep.notification:
        await _retryRuntimePermission();
        break;

      case PermissionStep.battery:
        await _requestBattery();
        break;

      case PermissionStep.overlay:
        await _requestOverlay();
        break;

      case PermissionStep.fullScreenIntent:
        await _requestFullScreenIntent();
        break;

      case PermissionStep.completed:
        break;
    }
  }

  Future<void> _retryRuntimePermission() async {
    final permission = state.currentPermission;

    if (permission == null) {
      return;
    }

    final sdk = await _service.getAndroidSdk();

    final attempts = _denialCount[permission] ?? 0;

    emit(state.copyWith(status: PermissionFlowStatus.requesting));

    final result = await _service.request(permission);

    if (result.isGranted) {
      _resetDenial(permission);
      await startPermissionFlow();
      return;
    }

    if (permission == Permission.sms &&
        sdk >= 33 &&
        await _service.isSideloaded()) {
      final rationale = await _service.shouldShowRequestRationale(
        Permission.sms,
      );

      if (attempts == 0 && !rationale) {
        _waitingForSettings = true;

        emit(state.copyWith(status: PermissionFlowStatus.restrictedSettings));

        return;
      }
    }

    if (result.isPermanentlyDenied) {
      emit(state.copyWith(status: PermissionFlowStatus.permanentlyDenied));

      return;
    }

    _denialCount[permission] = attempts + 1;

    emit(state.copyWith(status: PermissionFlowStatus.rationale));
  }

  Future<void> _requestBattery() async {
    _waitForSettings();

    await _service.requestBatteryOptimization();
  }

  Future<void> _requestOverlay() async {
    _waitForSettings();

    await _service.requestOverlay();
  }

  Future<void> _requestFullScreenIntent() async {
    _waitForSettings();

    await _service.openFullScreenIntentSettings();
  }

  Future<void> openRestrictedSettings() async {
    if (isClosed) {
      return;
    }

    _waitingForSettings = true;

    emit(state.copyWith(status: PermissionFlowStatus.waitingForSettings));

    await Future.delayed(const Duration(milliseconds: 300));

    if (isClosed || !_waitingForSettings) {
      return;
    }

    await _service.openRestrictedSettings();
  }

  Future<void> openAppSettings() async {
    if (isClosed) {
      return;
    }

    _waitingForSettings = true;

    emit(state.copyWith(status: PermissionFlowStatus.waitingForSettings));

    await Future.delayed(const Duration(milliseconds: 300));

    if (isClosed || !_waitingForSettings) {
      return;
    }

    await _service.openAppSettingsAction();
  }

  void _waitForSettings() {
    _waitingForSettings = true;

    emit(state.copyWith(status: PermissionFlowStatus.waitingForSettings));
  }

  Future<void> handleAppResumed() async {
    if (isClosed || _isRunning || !_waitingForSettings) {
      return;
    }

    await Future.delayed(const Duration(milliseconds: 1200));

    if (isClosed || _isRunning || !_waitingForSettings) {
      return;
    }

    _waitingForSettings = false;

    await startPermissionFlow(fromResume: true);
  }

  void _resetDenial(Permission permission) {
    _denialCount.remove(permission);
  }
}
