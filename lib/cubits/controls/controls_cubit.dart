import 'dart:async';
import 'package:another_telephony/telephony.dart';
import 'package:bloc/bloc.dart';
import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/repository/user_repo.dart';
import 'package:di_cqur/service/alarm_handle.dart';
import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:di_cqur/service/sms_listing_service.dart';
import 'package:di_cqur/shared_preference/control_status_prefs.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/app_preferences.dart';
import '../../db/db_model/command_log_model.dart';
import '../../db/db_model/device_status_model.dart';
import '../../repository/device_status_log.dart';
import '../../repository/sim_details_repo.dart';
import '../audit_logs/audit_log_cubit.dart';
import '../command_log/command_log_cubit.dart';
import '../device_status/device_status_cubit.dart';

part 'controls_state.dart';

class ControlCubit extends Cubit<ControlState> {
  //final DeviceStatusCubit deviceStatusCubit;
  final Telephony _telephony = Telephony.instance;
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

  /// Delivery status
  String dbStatus = 'no_response';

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
    int userId,
  ) async {
    commandLogCubit.addLog(
      CommandLog(
        userId: 1,
        phoneNo: phoneNo,
        command: command,
        sentAt: DateTime.now().toIso8601String(),
        status: status,
      ),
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
      userIdPin = site.panelUserID.padLeft(2, '0').toString() ?? '';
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

  Future<void> changeProtectionMode(String phoneNo, vale) =>
      _performAction(phoneNo, "MODE $vale", Colors.green, 1);

  Future<void> changePasscode(String phoneNo, vale) =>
      _performAction(phoneNo, "PASS $vale", Colors.green, 1);

  Future<void> dialCount(String phoneNo, vale) =>
      _performAction(phoneNo, "RETRY $vale", Colors.green, 1);

  Future<void> syncTime(String phoneNo, vale) =>
      _performAction(phoneNo, "Time $vale", Colors.green, 1);

  Future<void> hooterOnOff(String phoneNo, bool value) async {
    _performAction(
      phoneNo,
      value == true ? "SILENT 1" : "SILENT 0",
      Colors.green,
      1,
    );
    emit(state.copyWith(isHooterOn: value, errorMessage: null));
  }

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
    _performAction(phoneNo, "ARM", Colors.green, 1);
    emit(state.copyWith(isArmed: true, errorMessage: null));
  }

  Future<void> disarm(String phoneNo) async {
    _performAction(phoneNo, "DISARM", Colors.blue, 2);
    emit(state.copyWith(isArmed: false, errorMessage: null));
  }

  Future<void> panic(String phoneNo) =>
      _performAction(phoneNo, "PANIC", Colors.red, 3);

  Future<void> reset(String phoneNo) async {
    await NativeAlarmService.stopActiveAlarm();
    _performAction(phoneNo, "RESET", Colors.purple, 4);
  }

  Future<void> healthCheck(String phoneNo, int userId) =>
      _performAction(phoneNo, userId: userId, "STATUS", Colors.orange, 5);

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
  }) async {
    if (state.isLoading) return;

    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      this.phoneNumber = phoneNo;
      this.userId = userId;
      _pendingCommand = command;
      _commandSentAt = DateTime.now();
      print('send by reset> $command');
      await _sendSMS(phoneNo, command);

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

  Future<void> loadStatus() async {
    final value = await ControlStatusPrefs.instance.getString() ?? '';
    print(" Loaded from SharedPreferences: $value");

    emit(state.copyWith(status: value));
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

  Future<void> _sendSMS(String phoneNo, String command) async {
    if (!await _hasSmsPermission()) return;
    print("Message:> $command");
    String? _command = await detectCommand(command, phoneNo);
    print(" Sending SMS...");
    print("To: $phoneNo");
    print("Final message: $_command");
    print("Time: ${DateTime.now()}");

    print("Message1: $_command");
    if (_command == null || _command.trim().isEmpty) {
      print('No command to send — aborting SMS');
      return;
    }
    await SimSmsService.sendSms(
      phoneNumber: phoneNo,
      message: _command ?? '',
      statusListener: (status) {
        print('sms sent status => $status');
      },
    );

    await addCommandLogs(phoneNo, command, "Send", 1);
    // await _telephony.sendSms(
    //   to: phoneNo,
    //   message: _command ?? command,
    //   statusListener: _smsStatusListener,
    // );
  }

  void _smsStatusListener(SendStatus status) {
    switch (status) {
      case SendStatus.SENT:
        dbStatus = 'sent';
        break;
      case SendStatus.DELIVERED:
        dbStatus = 'delivered';
        break;
      default:
        dbStatus = 'no_response';
    }
  }

  /* -----------------------------------------------------------
      HANDLE STATUS RESPONSE
  ------------------------------------------------------------*/

  // Future<void> _handleStatus(SmsMessage message) async {
  //   saveDeviceHealthStatus(message.body);
  //   deviceStatusCubit.loadAll();
  //   emit(state.copyWith(rawStatusMessage: message.body, status: "STATUS"));
  // }

  /* -----------------------------------------------------------
      HANDLE CONFIRMATION
  ------------------------------------------------------------*/

  Future<void> _handleConfirmation(String body) async {
    final clean = body.replaceAll("DIGITALS ALERT:", "").trim();

    emit(state.copyWith(status: clean));

    debugPrint("CONFIRMATION: $clean");
  }

  /* -----------------------------------------------------------
      HANDLE ALARM EVENT
  ------------------------------------------------------------*/

  Future<void> _handleAlarm(String body) async {
    debugPrint("ALARM EVENT RECEIVED: $body");

    /// Save to alarm log DB
  }

  /* -----------------------------------------------------------
      CLEAR PENDING
  ------------------------------------------------------------*/

  void _clearPending() {
    _pendingCommand = null;
    _commandSentAt = null;
  }

  /*-------------------------------------------------------------------
  Update System status and hooter


   */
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
