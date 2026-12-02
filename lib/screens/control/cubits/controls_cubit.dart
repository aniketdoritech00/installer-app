import 'package:di_cqur/core/helper/alarm_time_mismatch_notifier.dart';
import 'package:di_cqur/core/preferences/control_status_pref.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/command_log_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';
import 'package:di_cqur/screens/command_logs/cubits/command_log_cubit.dart';
import 'package:di_cqur/screens/control/cubits/control_command_formatter.dart';
import 'package:di_cqur/screens/control/cubits/control_status_resolver.dart';
import 'package:di_cqur/screens/control/cubits/control_timer_manager.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:di_cqur/screens/settings/repositories/sim_details_repo.dart';
import 'package:permission_handler/permission_handler.dart';

part 'controls_state.dart';

/// Manages the **control screen** UI state only.
/// Responsibilities:
///   - ARM / DISARM flow with pending timers and failure tracking.
///   - Silent (hooter) toggle flow with pending timers.
///   - Loading status from DB / pref and emitting [ControlState].
///
/// Delegates internally:
///   - SMS command formatting  -> [ControlCommandFormatter]
///   - Timer + pref         -> [ControlTimerManager]
///   - Status resolution       -> [ControlStatusResolver]
class ControlCubit extends Cubit<ControlState> {
  final UserRepository userRepository;
  final SiteRepository repository;
  final SimDetailRepository simDetailRepository;
  final DeviceStatusRepository repo;
  final CommandLogCubit commandLogCubit;

  late final ControlCommandFormatter _commandFormatter;
  late final ControlTimerManager _timerManager;
  late final ControlStatusResolver _statusResolver;

  int? userId;
  String? phoneNumber;
  DeviceStatus? deviceStatus;
  String dbStatus = 'no_response';
  StreamSubscription? _mismatchSubscription;

  ControlCubit(
    this.commandLogCubit, {
    UserRepository? userRepository,
    SiteRepository? repository,
    SimDetailRepository? simDetailRepository,
    DeviceStatusRepository? repo,
  }) : userRepository = userRepository ?? UserRepository(),
       repository = repository ?? SiteRepository(),
       simDetailRepository = simDetailRepository ?? SimDetailRepository(),
       repo = repo ?? DeviceStatusRepository(),
       super(ControlState.initial()) {
    _commandFormatter = ControlCommandFormatter(
      siteRepository: this.repository,
      simDetailRepository: this.simDetailRepository,
    );
    _timerManager = ControlTimerManager();
    _statusResolver = ControlStatusResolver(deviceStatusRepository: this.repo);

    _mismatchSubscription = AlarmTimeMismatchNotifier.onMismatchStream.listen((
      event,
    ) {
      if (isClosed) return;
      if (phoneNumber != null) {
        if (event == null) {
          emit(state.copyWith(clearTimeMismatch: true));
        } else if (AlarmTimeMismatchNotifier.phonesMatch(
          phoneNumber!,
          event.phone,
        )) {
          emit(state.copyWith(timeMismatchEvent: event));
        }
      }
    });
  }

  /* -----------------------------------------------------------
      PERMISSIONS
  ------------------------------------------------------------*/

  Future<bool> _hasSmsPermission() async {
    var sms = await Permission.sms.status;
    var phone = await Permission.phone.status;

    if (!sms.isGranted) {
      sms = await Permission.sms.request();
    }
    if (!phone.isGranted) {
      phone = await Permission.phone.request();
    }

    return sms.isGranted && phone.isGranted;
  }

  Future<void> addCommandLogs(
    String phoneNo,
    String command,
    String status,
    int userId, {
    bool isAction = true,
  }) async {
    commandLogCubit.addLog(
      CommandLog(
        userId: 1,
        phoneNo: phoneNo,
        command: command,
        sentAt: DateTime.now().toIso8601String(),
        status: status,
      ),
      isAction: isAction,
    );
  }

  /* -----------------------------------------------------------
      SMS PROTOCOL DETECTION (kept for backward-compatibility)
  ------------------------------------------------------------*/

  Future<String?> detectCommand(String command, String phoneNo) async {
    debugPrint('[ControlCubit] detectCommand phone=$phoneNo cmd=$command');
    final result = await _commandFormatter.format(command, phoneNo);
    if (result == null) {
      emit(
        state.copyWith(isLoading: false, errorMessage: 'Site or SIM not found'),
      );
    }
    return result;
  }

  Future<void> syncTime(String simNumber, String payload) async {
    await sl<PanelCommandService>().syncTime(simNumber, payload);
  }

  Future<void> changePasscode(String phoneNo, String val) async {
    await sl<PanelCommandService>().changePasscode(phoneNo, val);
  }

  /* -----------------------------------------------------------
      ARM / DISARM
  ------------------------------------------------------------*/

  Future<void> arm(String phoneNo) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);
    _performArmDisarm(phoneNo, 'ARM');
    emit(
      state.copyWith(
        isArmingDisarming: true,
        armingDisarmingFailed: false,
        errorMessage: null,
        lastUpdatedPhone: normalized,
      ),
    );
    final bool wasFailed = await AppPreferences.get(
      '${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized',
      false,
    );
    await AppPreferences.put(
      '${PreferenceKeys.armDisarmIsRetry}_$normalized',
      wasFailed,
    );
    await AppPreferences.put(
      '${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized',
      false,
    );
    await AppPreferences.put(
      '${PreferenceKeys.armDisarmTargetState}_$normalized',
      true,
    );
    await _timerManager.saveArmDisarmPending(normalized, pending: true);
    _timerManager.startArmDisarmTimer(phoneNo, setArmingDisarmingFailed);
  }

  Future<void> disarm(String phoneNo) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);
    final bool wasFailed = await AppPreferences.get(
      '${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized',
      false,
    );
    await AppPreferences.put(
      '${PreferenceKeys.armDisarmIsRetry}_$normalized',
      wasFailed,
    );
    _performArmDisarm(phoneNo, 'DISARM');
    emit(
      state.copyWith(
        isArmingDisarming: true,
        armingDisarmingFailed: false,
        errorMessage: null,
        lastUpdatedPhone: normalized,
      ),
    );
    await AppPreferences.put(
      '${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized',
      false,
    );
    await AppPreferences.put(
      '${PreferenceKeys.armDisarmTargetState}_$normalized',
      false,
    );
    await _timerManager.saveArmDisarmPending(normalized, pending: true);
    _timerManager.startArmDisarmTimer(phoneNo, setArmingDisarmingFailed);
  }

  void setArmingDisarmingFailed(String phoneNo) async {
    _timerManager.cancelArmDisarmTimer();
    final normalized = AppPreferences.normalizePhone(phoneNo);
    await _timerManager.saveArmDisarmPending(normalized, pending: false);
    await AppPreferences.put(
      '${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized',
      true,
    );
    emit(
      state.copyWith(
        isArmingDisarming: false,
        armingDisarmingFailed: true,
        lastUpdatedPhone: normalized,
      ),
    );
  }

  /* -----------------------------------------------------------
      HOOTER / SILENT MODE
  ------------------------------------------------------------*/

  Future<void> hooterOnOff(String phoneNo, bool value) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);
    _performArmDisarm(phoneNo, value ? 'SILENT 1' : 'SILENT 0');
    emit(
      state.copyWith(
        isHooterOn: value,
        isSilentLoading: true,
        silentFailed: false,
        errorMessage: null,
        lastUpdatedPhone: normalized,
      ),
    );
    await AppPreferences.put(
      '${PreferenceKeys.isSilentMode}$normalized',
      value,
    );
    await AppPreferences.put(
      '${PreferenceKeys.silentModeLastAttemptFailed}_$normalized',
      false,
    );
    await _timerManager.saveSilentPending(normalized, pending: true);
    _timerManager.startSilentTimer(phoneNo, setSilentFailed);
  }

  void setSilentFailed(String phoneNo) async {
    _timerManager.cancelSilentTimer();
    final normalized = AppPreferences.normalizePhone(phoneNo);
    await _timerManager.saveSilentPending(normalized, pending: false);
    await AppPreferences.put(
      '${PreferenceKeys.silentModeLastAttemptFailed}_$normalized',
      true,
    );
    emit(
      state.copyWith(
        isSilentLoading: false,
        silentFailed: true,
        lastUpdatedPhone: normalized,
      ),
    );
  }

  Future<void> setSilentComplete(
    String phoneNo,
    bool success, {
    bool? isSilent,
  }) async {
    _timerManager.cancelSilentTimer();
    final normalized = AppPreferences.normalizePhone(phoneNo);
    await _timerManager.saveSilentPending(normalized, pending: false);
    await AppPreferences.put(
      '${PreferenceKeys.silentModeLastAttemptFailed}_$normalized',
      !success,
    );
    if (isSilent != null) {
      await AppPreferences.put(
        '${PreferenceKeys.isSilentMode}$normalized',
        isSilent,
      );
    }
    emit(
      state.copyWith(
        isSilentLoading: false,
        silentFailed: !success,
        isHooterOn: isSilent ?? state.isHooterOn,
        lastUpdatedPhone: normalized,
      ),
    );
  }

  /* -----------------------------------------------------------
      STATUS LOADING
  ------------------------------------------------------------*/

  Future<void> loadStatus({
    String phoneNo = '',
    bool? manualIsArmed,
    bool? manualIsPending,
    bool? manualHasFailed,
    bool? manualIsSilentLoading,
    String? body,
  }) async {
    phoneNumber = phoneNo;

    final cachedMismatch = await AlarmTimeMismatchNotifier.getLatest(phoneNo);
    if (cachedMismatch != null &&
        AlarmTimeMismatchNotifier.phonesMatch(cachedMismatch.phone, phoneNo)) {
      emit(state.copyWith(timeMismatchEvent: cachedMismatch));
    } else {
      emit(state.copyWith(timeMismatchEvent: null));
    }

    final result = await _statusResolver.resolve(
      phoneNo: phoneNo,
      saveArmDisarmPending: (p, v) =>
          _timerManager.saveArmDisarmPending(p, pending: v),
      saveSilentPending: (p, v) =>
          _timerManager.saveSilentPending(p, pending: v),
      restartArmDisarmTimer: (phone, secs) => _timerManager.startArmDisarmTimer(
        phone,
        setArmingDisarmingFailed,
        seconds: secs,
      ),
      restartSilentTimer: (phone, secs) =>
          _timerManager.startSilentTimer(phone, setSilentFailed, seconds: secs),
      cancelArmDisarmTimer: _timerManager.cancelArmDisarmTimer,
      cancelSilentTimer: _timerManager.cancelSilentTimer,
      manualIsArmed: manualIsArmed,
      manualIsPending: manualIsPending,
      manualHasFailed: manualHasFailed,
      manualIsSilentLoading: manualIsSilentLoading,
      body: body,
    );

    final normalizedPhone = AppPreferences.normalizePhone(phoneNo);
    final previousStatus = state.deviceStatus ?? deviceStatus;
    final incomingStatus = result.deviceStatus;
    final incomingReceivedAt = incomingStatus?.receivedAt.trim() ?? '';
    final incomingHasReceivedAt =
        incomingReceivedAt.isNotEmpty &&
        incomingReceivedAt.toUpperCase() != 'NA' &&
        incomingReceivedAt.toUpperCase() != 'N/A' &&
        incomingReceivedAt.toUpperCase() != 'NOT RECEIVED';
    final previousReceivedAt = previousStatus?.receivedAt.trim() ?? '';
    final previousHasReceivedAt =
        previousReceivedAt.isNotEmpty &&
        previousReceivedAt.toUpperCase() != 'NA' &&
        previousReceivedAt.toUpperCase() != 'N/A' &&
        previousReceivedAt.toUpperCase() != 'NOT RECEIVED';
    final previousIsSamePanel =
        previousStatus != null &&
        AppPreferences.normalizePhone(previousStatus.phoneNo) ==
            normalizedPhone;

    final resolvedDeviceStatus =
        !incomingHasReceivedAt && previousHasReceivedAt && previousIsSamePanel
        ? incomingStatus?.copyWith(receivedAt: previousReceivedAt)
        : incomingStatus;
    deviceStatus = resolvedDeviceStatus;

    emit(
      state.copyWith(
        status: result.statusString,
        isArmed: result.isArmed,
        isArmingDisarming: result.isArmingDisarming,
        armingDisarmingFailed: result.armingDisarmingFailed,
        isSilentLoading: result.isSilentLoading,
        silentFailed: result.silentFailed,
        isHooterOn: result.isSilent,
        lastUpdatedPhone: normalizedPhone,
        errorMessage: null,
        deviceStatus: resolvedDeviceStatus,
      ),
    );
  }

  Future<void> loadPropertyChange() async {
    final value = await ControlStatusPref.instance.getPropertyString() ?? '';
    final type = await ControlStatusPref.instance.getPropertyTypeString() ?? '';
    final systemStatus = await loadHooterStatus();
    emit(state.copyWith(isArmed: systemStatus, status: '$value:$type'));
  }

  Future<void> savePropertyTypeChange(String value) async {
    await ControlStatusPref.instance.savePropertyTypeString(value);
  }

  Future<void> loadPropertyTypeChange() async {
    final value =
        await ControlStatusPref.instance.getPropertyTypeString() ?? '';
    emit(state.copyWith(status: value));
  }

  Future<bool> loadHooterStatus() async {
    final systemStatus = await AppPreferences.getSystemStatus('38746237');
    return systemStatus.toUpperCase() == 'ARM';
  }

  /* -----------------------------------------------------------
      INTERNAL: SEND ARM/DISARM/SILENT SMS
  ------------------------------------------------------------*/

  Future<void> _performArmDisarm(String phoneNo, String command) async {
    if (!await _hasSmsPermission()) return;

    final normalized = AppPreferences.normalizePhone(phoneNo);
    emit(
      state.copyWith(
        isLoading: true,
        errorMessage: null,
        lastUpdatedPhone: normalized,
      ),
    );

    try {
      phoneNumber = phoneNo;
      if (command == 'ARM') {
        await sl<PanelCommandService>().arm(phoneNo);
      } else if (command == 'DISARM') {
        await sl<PanelCommandService>().disarm(phoneNo);
      } else if (command.startsWith('SILENT')) {
        await sl<PanelCommandService>().silentMode(
          phoneNo,
          command.contains('1'),
        );
      } else {
        await sl<PanelCommandService>().alertMessage(phoneNo, command);
      }
      await addCommandLogs(phoneNo, command, 'Send', 1);

      emit(state.copyWith(isLoading: false, status: 'Pending'));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          status: 'ERROR',
          errorMessage: e.toString(),
        ),
      );
    }
  }

  /* -----------------------------------------------------------
      LIFECYCLE
  ------------------------------------------------------------*/

  @override
  Future<void> close() {
    _mismatchSubscription?.cancel();
    _timerManager.dispose();
    return super.close();
  }
}

enum SmsType { status, confirmation, alarmEvent, unknown }
