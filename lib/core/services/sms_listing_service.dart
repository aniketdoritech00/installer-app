import 'package:di_cqur/core/services/command_dispatcher.dart';
import 'package:di_cqur/core/services/sim_sms_service.dart';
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
    'com.doritech.installer/sms_receiver',
  );

  bool _isListening = false;
  final Set<int> _processingInboxIds = {};
  final Set<int> _completedInboxIds = {};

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
          await sl<CommandDispatcher>().onNativeResolved(panelId);
          final controlPhone = controlCubit.phoneNumber;
          if (controlPhone != null && controlPhone.isNotEmpty) {
            final panel = await controlCubit.repository.getById(panelId);
            if (panel != null &&
                AppPreferences.normalizePhone(panel.simNumber) ==
                    AppPreferences.normalizePhone(controlPhone)) {
              await controlCubit.loadStatus(phoneNo: controlPhone);
            }
          }
        }
      } else if (call.method == 'onSmsReceived') {
        final Map<dynamic, dynamic>? args =
            call.arguments as Map<dynamic, dynamic>?;
        if (args != null) {
          final sender = args['sender']?.toString() ?? '';
          final body = args['body']?.toString() ?? '';
          final inboxId = (args['inboxId'] as num?)?.toInt();

          if (sender.isNotEmpty && body.isNotEmpty) {
            debugPrint(
              "🚨 [NativeSmsListener] Processing incoming SMS from $sender: $body",
            );
            await _processIncomingSms(
              body,
              sender,
              inboxId: inboxId,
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
    await _replayPendingIncomingSms(
      deviceStatusCubit,
      controlCubit,
      panelUserCubit,
      alarmCubit,
      zoneCubit,
      syncTimeCubit,
    );
  }

  Future<void> _replayPendingIncomingSms(
    DeviceStatusCubit deviceStatusCubit,
    ControlCubit controlCubit,
    PanelUserCubit panelUserCubit,
    AlarmCubit alarmCubit,
    ZoneCubit zoneCubit,
    SyncTimeCubit syncTimeCubit,
  ) async {
    final pendingMessages = await SimSmsService.getPendingIncomingSms();
    for (final message in pendingMessages) {
      final id = (message['id'] as num).toInt();
      final sender = message['sender']?.toString() ?? '';
      final body = message['body']?.toString() ?? '';
      if (sender.isEmpty || body.isEmpty) {
        debugPrint('[SmsService] Inbox record $id has an empty sender or body');
        continue;
      }

      await _processIncomingSms(
        body,
        sender,
        inboxId: id,
        cubit: deviceStatusCubit,
        controlCubit: controlCubit,
        panelUserCubit: panelUserCubit,
        alarmCubit: alarmCubit,
        zoneCubit: zoneCubit,
        syncTimeCubit: syncTimeCubit,
        isBackground: true,
      );
    }
  }

  Future<void> _processIncomingSms(
    String body,
    String sender, {
    required int? inboxId,
    required DeviceStatusCubit cubit,
    required ControlCubit controlCubit,
    required PanelUserCubit panelUserCubit,
    required AlarmCubit alarmCubit,
    required ZoneCubit zoneCubit,
    required SyncTimeCubit syncTimeCubit,
    required bool isBackground,
  }) async {
    if (inboxId != null &&
        (_completedInboxIds.contains(inboxId) ||
            !_processingInboxIds.add(inboxId))) {
      return;
    }
    try {
      await processIncomingSms(
        body,
        sender,
        cubit: cubit,
        controlCubit: controlCubit,
        panelUserCubit: panelUserCubit,
        isBackground: isBackground,
        alarmCubit: alarmCubit,
        zoneCubit: zoneCubit,
        syncTimeCubit: syncTimeCubit,
      );
      if (inboxId != null) {
        final acknowledged = await SimSmsService.acknowledgeIncomingSms(
          inboxId,
        );
        if (!acknowledged) {
          throw StateError('Native inbox did not acknowledge SMS $inboxId');
        }
        _completedInboxIds.add(inboxId);
      }
    } catch (error, stackTrace) {
      debugPrint(
        '[SmsService] Incoming SMS from $sender remains pending after processing error: '
        '$error\n$stackTrace',
      );
    } finally {
      if (inboxId != null) _processingInboxIds.remove(inboxId);
    }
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
