import 'package:another_telephony/telephony.dart';
import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/repository/alarm_repository.dart';
import 'package:di_cqur/service/sms_background_helper.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/device_status/device_status_cubit.dart';
import '../cubits/panel_user_setting/panel_user_setting_cubit.dart';
import '../cubits/sim_detail/sim_detail_cubit.dart';
import '../db/database_helper.dart';
import '../model/alarm_model.dart';
import '../repository/site_repo.dart';
import '../utils/sms_router.dart';
import 'alarm_vibration_ring.dart';

class SmsService {
  static final SmsService _instance = SmsService._internal();

  factory SmsService() => _instance;

  SmsService._internal();

  final Telephony _telephony = Telephony.instance;

  // final SimDetailCubit simDetailCubit;

  bool _isListening = false;

  // SmsService(this.simDetailCubit);

  Future<void> startListening(
    SimDetailCubit simDetailCubit,
    DeviceStatusCubit deviceStatusCubit,
    ControlCubit controlCubit,
    PanelUserCubit panelUserCubit,
    AlarmCubit alarmCubit,
  ) async {
    if (_isListening) return;
    final permission = await _telephony.requestSmsPermissions ?? false;
    if (!permission) return;

    _telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) async {
        if (message.body == null && message.address == null) return;
        final sender = message.address!;
        final body = message.body!;
        print("inside foreground lisner  ${body}");
        await processIncomingSms(
          body,
          sender,
          cubit: deviceStatusCubit,
          controlCubit: controlCubit,
          panelUserCubit: panelUserCubit,
          isBackground: false,
          alarmCubit: alarmCubit,
        );
        // if (message.body == null) return;
        //
        // final body = message.body!;
        // print("inside foreground  lisner${body}");
        // final type = SmsParser.detectType(body);
        // final parsed = SmsParser.parse(body);
        // print("inside foreground lisner${parsed}--${type}--${body} ");
        // final data = simDetailCubit.loadByUser(1);
        // print("inside foreground lisner${data}");
        // switch (type) {
        //   case SmsType.status:
        //     print("Cubit trigger for $parsed");
        //     // context.read<StatusCubit>().update(parsed);
        //     break;
        //
        //   case SmsType.zone:
        //     print("Cubit trigger for $parsed");
        //     // context.read<ZoneCubit>().update(parsed);
        //     break;
        //
        //   case SmsType.alert:
        //     print("Cubit trigger for $parsed");
        //     print("Parsed Alert: ${body}");
        //     await AlarmRepository.insertAlert(body, message.address);
        //     AlarmSoundService.startAlarm();
        //     break;
        //
        //   default:
        //     break;
        // }
      },
      onBackgroundMessage: backgroundMessageHandler,
      listenInBackground: true,
    );

    _isListening = true;
  }
}

class SmsParser {
  static SmsType detectType(String body) {
    if (body.contains("STATUS")) return SmsType.status;
    if (body.contains("ZONE")) return SmsType.zone;
    if (body.contains("ALERT")) return SmsType.alert;
    return SmsType.unknown;
  }

  static dynamic parse(String body) {
    final type = detectType(body);

    switch (type) {
      case SmsType.status:
        return StatusModel.fromSms(body);
      case SmsType.zone:
        return ZoneModel.fromSms(body);
      case SmsType.alert:
        return AlertModel.fromSms(body);
      default:
        return null;
    }
  }
}

enum SmsType { status, zone, alert, unknown }

class StatusModel {
  final String system;
  final String battery;

  StatusModel({required this.system, required this.battery});

  factory StatusModel.fromSms(String body) {
    return StatusModel(
      system: body.contains("ARMED") ? "ARMED" : "DISARMED",
      battery: body.contains("LOW") ? "LOW" : "NORMAL",
    );
  }
}

class ZoneModel {
  final int zoneNumber;
  final String state;

  ZoneModel({required this.zoneNumber, required this.state});

  factory ZoneModel.fromSms(String body) {
    final zone = int.parse(RegExp(r'\d+').firstMatch(body)?.group(0) ?? "0");

    return ZoneModel(
      zoneNumber: zone,
      state: body.contains("OPEN") ? "OPEN" : "CLOSED",
    );
  }
}

class AlertModel {
  final String message;

  AlertModel({required this.message});

  factory AlertModel.fromSms(String body) {
    return AlertModel(message: body);
  }
}
