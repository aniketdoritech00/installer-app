import 'dart:io';
import 'package:di_cqur/core/services/permission_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:permission_handler/permission_handler.dart';

part 'permission_state.dart';

class PermissionCubit extends Cubit<PermissionState> {
  PermissionCubit({PermissionService? service})
    : _service = service ?? PermissionService(),
      super(PermissionState.initial());

  final PermissionService _service;

  bool _isRunning = false;
  bool _waitingForSettings = false;

  // Token used to invalidate stale/duplicate resume callbacks (fixes
  // double-popup when Android fires AppLifecycleState.resumed twice).
  int _resumeToken = 0;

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

  Future<void> refreshPermissionStatuses() async {
    final sdk = await _service.getAndroidSdk();
    final Map<PermissionStep, PermissionStatus> statuses = {};

    final sideLoaded = await _service.isSideLoaded();
    final source = await _service.getInstallerSource();
    bool isRestricted = false;

    // Initial Core Permissions
    statuses[PermissionStep.sms] = await _service.getStatus(Permission.sms);
    statuses[PermissionStep.phone] = await _service.getStatus(Permission.phone);

    debugPrint('[PermissionCubit] SMS Status: ${statuses[PermissionStep.sms]}');

    // Security Verification (Android 13+)
    if (sdk >= 33) {
      isRestricted = await _service.isRestrictedSettingsActive();
      final isSmsGranted = statuses[PermissionStep.sms]!.isGranted;

      // We only show the restricted settings tile if:
      // 1. The app is actually restricted (Red status).
      // 2. OR it is a REAL side loaded app that hasn't granted SMS yet (for security awareness).
      if (isRestricted || (sideLoaded && !isSmsGranted)) {
        statuses[PermissionStep.restrictedSettings] =
            (isRestricted && !isSmsGranted)
            ? PermissionStatus.denied
            : PermissionStatus.granted;
      }
    }

    debugPrint('[PermissionCubit] --- Final Status Map ---');
    statuses.forEach((step, status) {
      debugPrint('[PermissionCubit] $step: $status');
    });
    debugPrint('[PermissionCubit] ------------------------');

    if (sdk >= 33) {
      statuses[PermissionStep.notification] = await _service.getStatus(
        Permission.notification,
      );
    } else {
      statuses[PermissionStep.storage] = await _service.getStatus(
        Permission.storage,
      );
    }

    statuses[PermissionStep.battery] =
        await _service.isBatteryOptimizationIgnored()
        ? PermissionStatus.granted
        : PermissionStatus.denied;

    if (sdk >= 34) {
      statuses[PermissionStep.fullScreenIntent] =
          await _service.canUseFullScreenIntent()
          ? PermissionStatus.granted
          : PermissionStatus.denied;
    }

    if (isClosed) return;
    emit(
      state.copyWith(
        permissionStatuses: statuses,
        isSideLoaded: sideLoaded,
        isRestricted: isRestricted,
        installerSource: source,
      ),
    );

    if (statuses.values.every((s) => s.isGranted)) {
      emit(state.copyWith(status: PermissionFlowStatus.allGranted));
    }
  }

  Future<void> requestStep(PermissionStep step) async {
    final sdk = await _service.getAndroidSdk();

    switch (step) {
      case PermissionStep.sms:
        await _handleRuntimePermission(
          Permission.sms,
          PermissionStep.sms,
          sdk: sdk,
        );
        break;
      case PermissionStep.phone:
        await _handleRuntimePermission(
          Permission.phone,
          PermissionStep.phone,
          sdk: sdk,
        );
        break;
      case PermissionStep.restrictedSettings:
        await openRestrictedSettings();
        break;
      case PermissionStep.notification:
        await _handleRuntimePermission(
          Permission.notification,
          PermissionStep.notification,
          sdk: sdk,
        );
        break;
      case PermissionStep.storage:
        await _handleRuntimePermission(
          Permission.storage,
          PermissionStep.storage,
          sdk: sdk,
        );
        break;
      case PermissionStep.battery:
        await _requestBattery();
        break;
      case PermissionStep.fullScreenIntent:
        await _requestFullScreenIntent();
        break;
      default:
        break;
    }

    await refreshPermissionStatuses();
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

    if (sdk < 33) {
      if (!await _handleRuntimePermission(
        Permission.storage,
        PermissionStep.storage,
        sdk: sdk,
      )) {
        return;
      }
    }

    if (!await _handleBatteryPermission()) {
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

    // Re-verify status with a short retry: right after returning from
    // system Settings (release builds especially), the first read can be
    // stale/cached, which was causing the popup to reappear even though
    // the user had already granted the permission.
    var status = await _getFreshStatus(permission);

    if (status.isGranted) {
      _resetDenial(permission);
      return true;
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

    if (permission == Permission.sms) {
      final isRestricted = await _service.isRestrictedSettingsActive();
      if (isRestricted) {
        debugPrint(
          '[PermissionCubit] SMS Restriction detected. Trying optimistic request...',
        );

        // Try requesting anyway. If the restriction was JUST lifted,
        // this will show the native dialog. If not, it fails silently.
        final result = await _service.request(permission);

        if (result.isGranted) {
          _resetDenial(permission);
          return true;
        }

        // If it's still denied and check says restricted, show our popup.
        emit(
          state.copyWith(
            step: PermissionStep.restrictedSettings,
            currentPermission: Permission.sms,
            status: PermissionFlowStatus.restrictedSettings,
          ),
        );
        return false;
      }
    }

    // Instead of automatically requesting, we show the native popup immediately.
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

    // If denied but not permanently, NOW we show the rationale/common popup
    emit(
      state.copyWith(
        step: step,
        currentPermission: permission,
        status: PermissionFlowStatus.rationale,
      ),
    );

    return false;
  }

  /// Reads permission status, and if it's not granted, re-checks once more
  /// after a short delay. This guards against stale/cached status reads
  /// right after returning from system Settings.
  Future<PermissionStatus> _getFreshStatus(Permission permission) async {
    var status = await _service.getStatus(permission);

    if (!status.isGranted) {
      await Future.delayed(const Duration(milliseconds: 400));

      if (!isClosed) {
        status = await _service.getStatus(permission);
      }
    }

    return status;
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
      case PermissionStep.storage:
        await _retryRuntimePermission();
        break;

      case PermissionStep.restrictedSettings:
        await openRestrictedSettings();
        break;

      case PermissionStep.battery:
        await _requestBattery();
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
      // After granting, we just refresh statuses so the UI updates.
      // We DON'T automatically start the next native popup.
      await refreshPermissionStatuses();
      return;
    }

    if (permission == Permission.sms &&
        sdk >= 33 &&
        await _service.isSideLoaded() &&
        await _service.isRestrictedSettingsActive()) {
      final rationale = await _service.shouldShowRequestRationale(
        Permission.sms,
      );

      // Only enter restrictedSettings status if the native bridge
      // confirms that the setting is actually blocked by Android.
      if (attempts < 1 && !rationale) {
        _denialCount[permission] = attempts + 1;
        _waitingForSettings = true;

        emit(
          state.copyWith(
            step: PermissionStep.restrictedSettings,
            status: PermissionFlowStatus.restrictedSettings,
          ),
        );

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

  Future<void> _requestFullScreenIntent() async {
    _waitForSettings();

    await _service.openFullScreenIntentSettings();
  }

  Future<void> openRestrictedSettings() async {
    if (isClosed) {
      return;
    }

    // Check one last time if it's already allowed before navigating away.
    final stillRestricted = await _service.isRestrictedSettingsActive();
    if (!stillRestricted) {
      debugPrint('[PermissionCubit] Already allowed, just requesting SMS.');
      await _service.request(Permission.sms);
      await startPermissionFlow();
      return;
    }

    // 1. Trigger the dummy request to wake up the 3-dot menu.
    _service.request(Permission.sms);

    _waitingForSettings = true;
    _resumeToken = DateTime.now().millisecondsSinceEpoch;

    await Future.delayed(const Duration(milliseconds: 200));

    // 2. Open settings.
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

    // Bump the token before the await gap below. If a second resume event
    // fires while we're still waiting, its token won't match anymore and
    // this (stale) continuation will bail out instead of double-triggering
    // the permission flow / dialog.
    final myToken = ++_resumeToken;

    // Wait for the OS to update.
    await Future.delayed(const Duration(milliseconds: 1500));

    if (isClosed ||
        _isRunning ||
        !_waitingForSettings ||
        myToken != _resumeToken) {
      return;
    }

    _waitingForSettings = false;

    // Force a full state refresh from the service
    await startPermissionFlow(fromResume: true);

    // Check if the restriction is now gone in the NEW state
    if (!state.isRestricted) {
      debugPrint(
        '[PermissionCubit] Restriction LIFTED! Prompting for SMS now.',
      );
      await requestStep(PermissionStep.sms);
    } else {
      debugPrint(
        '[PermissionCubit] Still showing restricted after resume. Manual tap required.',
      );
    }
  }

  void _resetDenial(Permission permission) {
    _denialCount.remove(permission);
  }

  void clearFlowStatus() {
    if (!isClosed) {
      emit(state.copyWith(status: PermissionFlowStatus.initial));
    }
  }

  void clearWaitingForSettings() {
    _waitingForSettings = false;
  }
}
