import 'package:di_cqur/ui/screens/commands/command_log_cubit.dart';
import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/repository/user_repo.dart';
import 'package:di_cqur/service/alarm_handle.dart';
import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:di_cqur/shared_preference/control_status_prefs.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../db/db_model/command_log_model.dart';
import '../../db/db_model/device_status_model.dart';
import '../../repository/device_status_log.dart';
import '../../repository/sim_details_repo.dart';
import '../audit_logs/audit_log_cubit.dart';

part 'controls_state.dart';

class ControlCubit extends Cubit<ControlState> {
  final AuditLogCubit auditLogCubit = AuditLogCubit();
  final UserRepository userRepository = UserRepository();
  final SiteRepository repository = SiteRepository();
  final SimDetailRepository simDetailRepository = SimDetailRepository();
  final DeviceStatusRepository repo = DeviceStatusRepository();
  final CommandLogCubit commandLogCubit;

  /// Track current command
  String? _pendingCommand;
  DateTime? _commandSentAt;
  int? userId;
  String? phoneNumber;
  DeviceStatus? deviceStatus;

  /// Delivery status
  String dbStatus = 'no_response';

  Timer? _armDisarmTimer;
  Timer? _silentTimer;

  ControlCubit(this.commandLogCubit) : super(ControlState.initial()) {
    //_startListeningSms();
  }

  //this.deviceStatusCubit
  // void saveDeviceHealthStatus(String? status) async {
  //   if (userId == null || phoneNumber == null) {
  //     print("userId or phoneNumber is null");
  //     return;
  //   }
  //
  //   final int safeUserId = userId!;
  //   final String safePhone = phoneNumber!;
  //   final DeviceStatusRepository repo = DeviceStatusRepository();
  //   final deviceStatus = parseSmsResponse(
  //     safeUserId,
  //     safePhone,
  //     status ?? '', // adjust field name
  //   );
  //
  //   await repo.insert(deviceStatus);
  // }
  /* -----------------------------------------------------------
      PERMISSIONS
  ------------------------------------------------------------*/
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

  // Future<bool> _hasPermission() async {
  //   return await _telephony.requestPhoneAndSmsPermissions ?? false;
  // }

  Future<bool> _hasSmsPermission() async {
    final sms = await Permission.sms.status;
    final phone = await Permission.phone.status;
    return sms.isGranted && phone.isGranted;
  }

  Future<String?> detectCommand(String command, String phoneNo) async {
    //  Get Site
    print("Site details present $phoneNo  , -> $command");
    final site = await repository.getByPhone(phoneNo);
    print("Site details present ${site?.simNumber}  , -> ${site?.siteName}");
    if (site == null) {
      print(
        "inside If check Site details present ${site?.simNumber}  , -> ${site?.siteName}",
      );
      emit(state.copyWith(isLoading: false, errorMessage: 'Site not found'));
      return null;
    }

    //  Get SIM
    final sim = await simDetailRepository.getById();
    print("Sim Details -> ${sim?.number} ${sim?.subscriptionId}");
    if (sim == null || sim.number == null || sim.number!.isEmpty) {
      emit(state.copyWith(isLoading: false, errorMessage: 'SIM not found'));
      return null;
    }

    final protectionMode = site.smsProtocolType.toLowerCase();
    final int panelPin = int.tryParse(site.panelPin) ?? 0;
    print("Site details present ${site.simNumber}  , -> $protectionMode");
    // User ID PIN
    String userIdPin = '';
    if (site.panelUserID.isNotEmpty) {
      //userIdPin = int.tryParse(site.panelUserID.toString()) ?? 0;
      userIdPin = site.panelUserID.padLeft(1, '0').toString();
    }

    final requiresPin = protectionMode == 'id-passcode';
    final passcodeMode = protectionMode == 'passcode';

    String smsMessage;

    // if (command.toUpperCase().contains("USP")) {
    //   smsMessage = "$userIdPin $command";
    //   return smsMessage;
    // } else
    if (requiresPin || passcodeMode) {
      smsMessage = passcodeMode
          ? ("$userIdPin$panelPin $command")
          : "$panelPin $command";
      return smsMessage;
    } else {
      smsMessage = command;
      return smsMessage;
    }
  }

  /* -----------------------------------------------------------
      COMMAND ACTIONS
  ------------------------------------------------------------*/
  /* ------------------------------------------------------------ */
  Future<void> alertMessage(String phoneNo, vale) =>
      _performAction(phoneNo, "MSG $vale", Colors.green, 1);

  Future<void> alarmTime(String phoneNo, vale) =>
      _performAction(phoneNo, "ALARM $vale", Colors.green, 1);

  Future<void> autoSwitch(String phoneNo, vale) =>
      _performAction(phoneNo, "AUTO $vale", Colors.green, 1);

  Future<void> delayTime(String phoneNo, vale) =>
      _performAction(phoneNo, "DELAY $vale", Colors.green, 1);

  Future<void> changeProtectionMode(
    String phoneNo,
    String modeValue, {
    String? overridePin,
    String? overrideUserId,
    String? overrideProtocol,
  }) async {
    String command = "MODE $modeValue";

    // If override values are provided (for new site creation), use them directly
    if (overrideProtocol != null) {
      final pin = overridePin ?? "";
      final userId = (overrideUserId ?? "").padLeft(2, '0');

      if (overrideProtocol == 'Passcode') {
        // According to detectCommand: 'passcode' mode uses ID + PIN
        command = "$userId$pin $command";
      } else if (overrideProtocol == 'ID-Passcode') {
        // According to detectCommand: 'id-passcode' mode uses only PIN
        command = "$pin $command";
      }

      await _performAction(
        phoneNo,
        command,
        Colors.green,
        1,
        skipDetection: true,
      );
    } else {
      await _performAction(phoneNo, command, Colors.green, 1);
    }
  }

  Future<void> changePasscode(String phoneNo, vale) =>
      _performAction(phoneNo, "PASS $vale", Colors.green, 1);

  Future<void> dialCount(String phoneNo, vale) =>
      _performAction(phoneNo, "RETRY $vale", Colors.green, 1);

  Future<void> syncTime(String phoneNo, vale) =>
      _performAction(phoneNo, "Time $vale", Colors.green, 1, isAction: false);

  Future<void> hooterOnOff(String phoneNo, bool value) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);
    _performAction(
      phoneNo,
      value == true ? "SILENT 1" : "SILENT 0",
      Colors.green,
      1,
    );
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
      "${PreferenceKeys.silentModeLastAttemptFailed}_$normalized",
      false,
    );
    await _saveSilentPending(normalized, true);
    _startSilentTimer(phoneNo);
  }

  Future<void> _saveSilentPending(String normalizedPhone, bool pending) async {
    await AppPreferences.put(
      "${PreferenceKeys.silentModePending}_$normalizedPhone",
      pending,
    );
    if (pending) {
      await AppPreferences.put(
        "${PreferenceKeys.silentModeStartTime}_$normalizedPhone",
        DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  void _startSilentTimer(String phoneNo, [int seconds = 90]) {
    _silentTimer?.cancel();
    _silentTimer = Timer(Duration(seconds: seconds), () {
      setSilentFailed(phoneNo);
    });
  }

  void setSilentFailed(String phoneNo) async {
    _silentTimer?.cancel();
    final normalized = AppPreferences.normalizePhone(phoneNo);
    await _saveSilentPending(normalized, false);
    await AppPreferences.put(
      "${PreferenceKeys.silentModeLastAttemptFailed}_$normalized",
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
    _silentTimer?.cancel();
    final normalized = AppPreferences.normalizePhone(phoneNo);
    await _saveSilentPending(normalized, false);
    await AppPreferences.put(
      "${PreferenceKeys.silentModeLastAttemptFailed}_$normalized",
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

  Future<void> fetchZonesAll(String phoneNo, String command) =>
      _performAction(phoneNo, command, Colors.green, 1, isAction: false);

  Future<void> zonePropertyUpdate(String phoneNo, String command) =>
      _performAction(phoneNo, "ZONE $command", Colors.green, 1);

  Future<void> zoneDisable(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 0", Colors.green, 1);

  Future<void> zoneInstant(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 1", Colors.blue, 2);

  Future<void> zoneDelayed(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 2", Colors.red, 3);

  Future<void> fireMode(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 3", Colors.orange, 4);

  Future<void> autoConfig(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 4", Colors.green, 5);

  Future<void> tiltSensor(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 5", Colors.blue, 6);

  Future<void> vibrationSensor(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 6", Colors.red, 7);

  Future<void> tiltVibration(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 7", Colors.purple, 8);

  Future<void> switchMode(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 8", Colors.green, 9);

  Future<void> hooter(String phoneNo, int zoneNumber) =>
      _performAction(phoneNo, "ZONE 9", Colors.blue, 10);

  Future<void> arm(String phoneNo) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);
    _performAction(phoneNo, "ARM", Colors.green, 1);
    emit(
      state.copyWith(
        isArmingDisarming: true,
        armingDisarmingFailed: false,
        errorMessage: null,
        lastUpdatedPhone: normalized,
      ),
    );

    final bool wasFailed = await AppPreferences.get(
      "${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized",
      false,
    );
    await AppPreferences.put(
      "${PreferenceKeys.armDisarmIsRetry}_$normalized",
      wasFailed,
    );

    await AppPreferences.put(
      "${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized",
      false,
    );
    await AppPreferences.put(
      "${PreferenceKeys.armDisarmTargetState}_$normalized",
      true,
    );
    await _saveArmDisarmPending(normalized, true);
    _startArmDisarmTimer(phoneNo);
  }

  Future<void> disarm(String phoneNo) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);
    
    final bool wasFailed = await AppPreferences.get(
      "${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized",
      false,
    );
    await AppPreferences.put(
      "${PreferenceKeys.armDisarmIsRetry}_$normalized",
      wasFailed,
    );

    _performAction(phoneNo, "DISARM", Colors.blue, 2);
    emit(
      state.copyWith(
        isArmingDisarming: true,
        armingDisarmingFailed: false,
        errorMessage: null,
        lastUpdatedPhone: normalized,
      ),
    );

    await AppPreferences.put(
      "${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized",
      false,
    );
    await AppPreferences.put(
      "${PreferenceKeys.armDisarmTargetState}_$normalized",
      false,
    );
    await _saveArmDisarmPending(normalized, true);
    _startArmDisarmTimer(phoneNo);
  }

  Future<void> _saveArmDisarmPending(
    String normalizedPhone,
    bool pending,
  ) async {
    await AppPreferences.put(
      "${PreferenceKeys.armDisarmPending}_$normalizedPhone",
      pending,
    );
    if (pending) {
      await AppPreferences.put(
        "${PreferenceKeys.armDisarmStartTime}_$normalizedPhone",
        DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  void _startArmDisarmTimer(String phoneNo, [int seconds = 90]) {
    _armDisarmTimer?.cancel();
    _armDisarmTimer = Timer(Duration(seconds: seconds), () {
      setArmingDisarmingFailed(phoneNo);
    });
  }

  void setArmingDisarmingFailed(String phoneNo) async {
    _armDisarmTimer?.cancel();
    final normalized = AppPreferences.normalizePhone(phoneNo);
    await _saveArmDisarmPending(normalized, false);
    await AppPreferences.put(
      "${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized",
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

  @override
  Future<void> close() {
    _armDisarmTimer?.cancel();
    return super.close();
  }

  Future<void> panic(String phoneNo) =>
      _performAction(phoneNo, "PANIC", Colors.red, 3);

  Future<void> reset(String phoneNo) async {
    await NativeAlarmService.stopActiveAlarm();
    _performAction(phoneNo, "RESET", Colors.purple, 4);
  }

  Future<void> healthCheck(String phoneNo, int userId) =>
      _performAction(
    phoneNo,
    userId: userId,
    "STATUS",
    Colors.orange,
    5,
    isAction: false,
  );

  Future<void> zoneLabelUpdate(
    String zoneLabel,
    String zoneNumber,
    String phoneNo,
  ) => _performAction(phoneNo, "LABEL $zoneNumber,$zoneLabel", Colors.green, 1);

  Future<void> _performAction(
    String phoneNo,
    String command,
    Color color,
    int index, {
    int? userId, // optional named parameter
    bool skipDetection = false,
    bool isAction = true,
  }) async {
    if (state.isLoading) return;

    final normalized = AppPreferences.normalizePhone(phoneNo);
    emit(
      state.copyWith(
        isLoading: true,
        errorMessage: null,
        lastUpdatedPhone: normalized,
      ),
    );

    try {
      this.phoneNumber = phoneNo;
      this.userId = userId;
      _pendingCommand = command;
      _commandSentAt = DateTime.now();

      if (skipDetection) {
        await SimSmsService.sendSms(
          phoneNumber: phoneNo,
          message: command,
          statusListener: (status) {
            print('sms sent status => $status');
          },
        );
        await addCommandLogs(phoneNo, command, "Send", 1, isAction: isAction);
      } else {
        await _sendSMS(phoneNo, command, isAction: isAction);
      }

      emit(
        state.copyWith(
          isLoading: false,
          status: 'Pending',
          statusColor: color,
          buttonIndex: index,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          status: "ERROR",
          statusColor: Colors.red,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> loadStatus({
    String phoneNo = "",
    bool? manualIsArmed,
    bool? manualIsPending,
    bool? manualHasFailed,
    bool? manualIsSilentLoading,
    String? body,
  }) async {
    final normalized = AppPreferences.normalizePhone(phoneNo);
    
    // Store for lifecycle refresh tracking
    this.phoneNumber = phoneNo;

    // 1. Get current status string (for other UI parts)
    final value = await ControlStatusPrefs.instance.getString() ?? '';

    // 2. Determine Arm/Disarm state
    bool isArmed;
    if (manualIsArmed != null) {
      isArmed = manualIsArmed;
      await AppPreferences.put(
        '${PreferenceKeys.isArmDisarm}$normalized',
        isArmed,
      );
      await AppPreferences.put(
        '${PreferenceKeys.prePanicArmState}_$normalized',
        isArmed,
      );
    } else {
      isArmed = await AppPreferences.get(
        '${PreferenceKeys.isArmDisarm}$normalized',
        false,
      );
    }

    if (!(manualIsPending ?? true)) {
      String extractedStatus = '';
      if (body != null && body.isNotEmpty) {
        final parsed = parseSmsResponse(0, phoneNo, body);
        extractedStatus = parsed.systemStatus;
        if (extractedStatus.isEmpty) {
          extractedStatus = AppUtils.cleanSystemStatusBody(body);
        }
      }

      var result = await repo.updateLatestStatus(
        phoneNo: phoneNo,
        systemStatus: extractedStatus,
      );
      print("table update => $extractedStatus $result $phoneNo");

      if (extractedStatus.isNotEmpty) {
        await AppPreferences.setSystemStatus(normalized, extractedStatus);
      }
    }

    // 3. Database fallback for system status
    deviceStatus = await repo.getLatestByPhone(phoneNo);
    if (manualIsArmed == null &&
        deviceStatus != null &&
        deviceStatus!.systemStatus.isNotEmpty) {
      final String sysStatus = AppUtils.cleanSystemStatusBody(
        deviceStatus!.systemStatus.toUpperCase(),
      );

      if (sysStatus == "ARMED") {
        isArmed = true;
        await AppPreferences.put(
          '${PreferenceKeys.isArmDisarm}$normalized',
          true,
        );
        await AppPreferences.put(
          '${PreferenceKeys.prePanicArmState}_$normalized',
          true,
        );
      } else if (sysStatus == "DISARMED") {
        isArmed = false;
        await AppPreferences.put(
          '${PreferenceKeys.isArmDisarm}$normalized',
          false,
        );
        await AppPreferences.put(
          '${PreferenceKeys.prePanicArmState}_$normalized',
          false,
        );
      } else if (sysStatus == "RESET") {
        final bool prePanicIsArmed = await AppPreferences.get(
          '${PreferenceKeys.prePanicArmState}_$normalized',
          await AppPreferences.get('${PreferenceKeys.isArmDisarm}$normalized', false),
        );
        isArmed = prePanicIsArmed;
        await AppPreferences.put(
          '${PreferenceKeys.isArmDisarm}$normalized',
          prePanicIsArmed,
        );
      } else if (sysStatus == "PANIC") {
        isArmed = await AppPreferences.get(
          '${PreferenceKeys.isArmDisarm}$normalized',
          false,
        );
      }

      // Sync the raw status message to preferences for the dashboard
      await AppPreferences.setSystemStatus(
        normalized,
        deviceStatus!.systemStatus,
      );
    }

    // Ensure deviceStatus has a valid systemStatus fallback derived from isArmed
    if (deviceStatus == null || deviceStatus!.systemStatus.isEmpty) {
      final status = await AppPreferences.getSystemStatus(normalized);

      deviceStatus = DeviceStatus(
        phoneNo: phoneNo,
        mainsPower: deviceStatus?.mainsPower ?? "NA",
        solarPower: deviceStatus?.solarPower ?? "NA",
        battery: deviceStatus?.battery ?? "NA",
        signal: deviceStatus?.signal ?? "NA",
        systemStatus: status,
        wiredStatus: deviceStatus?.wiredStatus ?? "",
        rfStatus: deviceStatus?.rfStatus ?? "",
        wiredAlarm: deviceStatus?.wiredAlarm ?? "",
        rfAlarm: deviceStatus?.rfAlarm ?? "",
        extAlarm: deviceStatus?.extAlarm ?? "",
        receivedAt:
            deviceStatus?.receivedAt ?? DateTime.now().toIso8601String(),
      );
    }

    // 4. Handle Loading/Pending state
    bool isPending;
    if (manualIsPending != null) {
      isPending = manualIsPending;
    } else {
      isPending = await AppPreferences.get(
        "${PreferenceKeys.armDisarmPending}_$normalized",
        false,
      );
    }

    // Safety check: If current status matches target state, pending operation is completed
    final dynamic targetStateVal = await AppPreferences.get(
      "${PreferenceKeys.armDisarmTargetState}_$normalized",
      null,
    );
    if (targetStateVal is bool && targetStateVal == isArmed && isPending) {
      isPending = false;
      await _saveArmDisarmPending(normalized, false);
    }

    bool stillLoading = false;
    if (isPending) {
      final int startTime = await AppPreferences.get(
        "${PreferenceKeys.armDisarmStartTime}_$normalized",
        0,
      );
      final int now = DateTime.now().millisecondsSinceEpoch;
      final int elapsed = (now - startTime) ~/ 1000;
      if (elapsed < 90) {
        stillLoading = true;
        _startArmDisarmTimer(phoneNo, 90 - elapsed);
      } else {
        await _saveArmDisarmPending(normalized, false);
      }
    }

    // Force loader to stop if manualIsPending is strictly false
    if (manualIsPending == false) {
      stillLoading = false;
    }

    if (!stillLoading) {
      _armDisarmTimer?.cancel();
    }

    // 5. Handle Failure state
    bool hasFailed;
    if (manualHasFailed != null) {
      hasFailed = manualHasFailed;
    } else {
      hasFailed = await AppPreferences.get(
        "${PreferenceKeys.armDisarmLastAttemptFailed}_$normalized",
        false,
      );
    }

    // --- Silent Mode Loading Logic ---
    bool isSilentLoading;
    if (manualIsSilentLoading != null) {
      isSilentLoading = manualIsSilentLoading;
    } else {
      isSilentLoading = await AppPreferences.get(
        "${PreferenceKeys.silentModePending}_$normalized",
        false,
      );
    }

    bool stillSilentLoading = false;
    if (isSilentLoading) {
      final int startTime = await AppPreferences.get(
        "${PreferenceKeys.silentModeStartTime}_$normalized",
        0,
      );
      final int now = DateTime.now().millisecondsSinceEpoch;
      final int elapsed = (now - startTime) ~/ 1000;
      if (elapsed < 90) {
        stillSilentLoading = true;
        _startSilentTimer(phoneNo, 90 - elapsed);
      } else {
        await _saveSilentPending(normalized, false);
      }
    }

    if (!stillSilentLoading) {
      _silentTimer?.cancel();
    }

    bool silentFailed = await AppPreferences.get(
      "${PreferenceKeys.silentModeLastAttemptFailed}_$normalized",
      false,
    );

    bool isSilent = await AppPreferences.get(
      '${PreferenceKeys.isSilentMode}$normalized',
      false,
    );

    print(
      "Emitting ControlState: isArmed=$isArmed, isLoading=$stillLoading, hasFailed=$hasFailed, isSilentLoading=$stillSilentLoading for $normalized",
    );

    emit(
      state.copyWith(
        status: value,
        isArmed: isArmed,
        isArmingDisarming: stillLoading,
        armingDisarmingFailed: hasFailed,
        isSilentLoading: stillSilentLoading,
        silentFailed: silentFailed,
        isHooterOn: isSilent,
        lastUpdatedPhone: normalized,
        errorMessage: null,
        deviceStatus: deviceStatus,
      ),
    );
  }

  Future<void> loadPropertyChange() async {
    final value = await ControlStatusPrefs.instance.getPropertyString() ?? '';
    final type =
        await ControlStatusPrefs.instance.getPropertyTypeString() ?? '';
    final systemStatus = await loadHooterStatus();
    print("Loaded from SharedPreferences: $value");
    emit(state.copyWith(isArmed: systemStatus, status: "$value:$type"));
  }

  // Save a value (string) to SharedPreferences
  Future<void> savePropertyTypeChange(String value) async {
    await ControlStatusPrefs.instance.savePropertyTypeString(value);
    print(" Saved value to SharedPreferences: $value");
  }

  // Load the value and emit to Cubit state
  Future<void> loadPropertyTypeChange() async {
    final value =
        await ControlStatusPrefs.instance.getPropertyTypeString() ?? '';
    print("Loaded from SharedPreferences: $value");
    emit(state.copyWith(status: value));
  }

  /* -----------------------------------------------------------
      SEND SMS
  ------------------------------------------------------------*/

  Future<void> _sendSMS(String phoneNo, String command, {bool isAction = true}) async {
    if (!await _hasSmsPermission()) return;
    print("Message:> $command");
    String? sendCmd = await detectCommand(command, phoneNo);
    print(" Sending SMS...");
    print("To: $phoneNo");
    print("Final message: $sendCmd");
    print("Time: ${DateTime.now()}");

    print("Message1: $sendCmd");
    if (sendCmd == null || sendCmd.trim().isEmpty) {
      print('No command to send — aborting SMS');
      return;
    }
    await SimSmsService.sendSms(
      phoneNumber: phoneNo,
      message: sendCmd,
      statusListener: (status) {
        print('sms sent status => $status');
      },
    );

    await addCommandLogs(phoneNo, command, "Send", 1, isAction: isAction);
  }

  Future<bool> loadHooterStatus() async {
    final systemStatus = await AppPreferences.getSystemStatus("38746237");
    if (systemStatus.toUpperCase() == "ARM") {
      return true;
    } else {
      return false;
    }
    // emit(state.copyWith(
    //   isHooterOn: isHooter,
    // ));
  }
}

enum SmsType { status, confirmation, alarmEvent, unknown }
