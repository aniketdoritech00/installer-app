import 'package:di_cqur/core/services/command_dispatcher.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/sms_router.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';

class SmsService {
  static final SmsService _instance = SmsService._internal();

  factory SmsService() => _instance;

  SmsService._internal();

  static const MethodChannel _smsReceiverChannel = MethodChannel(
    'com.doritech.di_cqur/sms_receiver',
  );

  bool _isListening = false;

  Future<void> startListening(
    SimDetailCubit simDetailCubit,
    DeviceStatusCubit deviceStatusCubit,
    ControlCubit controlCubit,
    PanelUserCubit panelUserCubit,
    AlarmCubit alarmCubit,
    ZoneCubit zoneCubit,
    SyncTimeCubit syncTimeCubit,
  ) async {
    if (_isListening) return;

    _smsReceiverChannel.setMethodCallHandler((call) async {
      if (call.method == 'commandsChanged') {
        final Map<dynamic, dynamic>? args =
            call.arguments as Map<dynamic, dynamic>?;
        final panelId = args?['panelId'] as int?;
        if (panelId != null) {
          debugPrint(
            "🚨 [NativeSmsListener] Native command resolved for panel $panelId",
          );
          sl<CommandDispatcher>().onNativeResolved(panelId);
        }
      } else if (call.method == 'onSmsReceived') {
        final Map<dynamic, dynamic>? args =
            call.arguments as Map<dynamic, dynamic>?;
        if (args != null) {
          final sender = args['sender']?.toString() ?? '';
          final body = args['body']?.toString() ?? '';

          if (sender.isNotEmpty && body.isNotEmpty) {
            debugPrint(
              "🚨 [NativeSmsListener] Processing incoming SMS from $sender: $body",
            );
            await processIncomingSms(
              body,
              sender,
              cubit: deviceStatusCubit,
              controlCubit: controlCubit,
              panelUserCubit: panelUserCubit,
              isBackground: false,
              alarmCubit: alarmCubit,
              zoneCubit: zoneCubit,
              syncTimeCubit: syncTimeCubit,
            );
          }
        }
      }
    });

    _isListening = true;
    debugPrint(
      "✅ [SmsService] Native SMS MethodChannel listener initialized successfully.",
    );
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
