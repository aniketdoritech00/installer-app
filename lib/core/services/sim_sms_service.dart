import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/data/models/sim_info_model.dart';

typedef SmsStatusListener = void Function(String status);

class SimSmsService {
  static const _channel = MethodChannel('sim_sms_channel');
  static final Map<String, SmsStatusListener> _listeners = {};
  static bool _handlerSet = false;

  static void _ensureHandler() {
    if (_handlerSet) return;
    _handlerSet = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSmsStatus') {
        final data = Map<String, dynamic>.from(call.arguments);
        final messageId = data['messageId'] as String?;
        final status = data['status'] as String?;
        if (messageId != null && status != null) {
          _listeners[messageId]?.call(status);
        }
      }
    });
  }

  static Future<List<Map<String, dynamic>>> getPendingIncomingSms() async {
    final dynamic result = await _channel.invokeMethod('getPendingIncomingSms');
    if (result is! List) {
      throw const FormatException('Native SMS inbox response is not a list');
    }
    return result
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  static Future<bool> acknowledgeIncomingSms(int id) async {
    final result = await _channel.invokeMethod<bool>('acknowledgeIncomingSms', {
      'id': id,
    });
    return result == true;
  }

  /// Fetches active SIMs from native side and returns them as a list of [SimInfoModel].
  static Future<List<SimInfoModel>> getSimList() async {
    try {
      final status = await Permission.phone.status;
      if (!status.isGranted) {
        await Permission.phone.request();
      }

      final dynamic raw = await _channel.invokeMethod('getSimList');
      if (raw == null || raw is! List) return [];

      final List<SimInfoModel> simList = raw
          .map((e) => SimInfoModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();

      debugPrint("[SimSmsService] fetched SIM list count: ${simList.length}");
      return simList;
    } on PlatformException catch (e) {
      debugPrint("[SimSmsService] PlatformException getting SIM list: $e");
      return [];
    } catch (e, stackTrace) {
      debugPrint("[SimSmsService] Failed to get SIM list: $e\n$stackTrace");
      return [];
    }
  }

  static Future<bool> sendSms({
    required String phoneNumber,
    required String message,
    int? subId,
    SmsStatusListener? statusListener,
  }) async {
    _ensureHandler();

    int? resolvedSubId = subId ?? await AppPreferences.getSelectedSubId();
    debugPrint('[SimSmsService] resolved subId from prefs: => $resolvedSubId');

    if (resolvedSubId == null || resolvedSubId <= 0) {
      try {
        final sims = await getSimList();
        if (sims.isNotEmpty) {
          resolvedSubId = sims.first.subId;
          debugPrint(
            '[SimSmsService] Fallback to first active SIM subId: $resolvedSubId',
          );
        } else {
          resolvedSubId = -1;
        }
      } catch (e) {
        debugPrint('[SimSmsService] getSimList failed: $e');
        resolvedSubId = -1;
      }
    }

    final messageId = DateTime.now().microsecondsSinceEpoch.toString();
    if (statusListener != null) {
      _listeners[messageId] = statusListener;
    }

    final cleanPhone = phoneNumber
        .trim()
        .replaceAll(' ', '')
        .replaceAll('-', '');
    debugPrint(
      '[SimSmsService] Sending SMS to: $cleanPhone with subId: $resolvedSubId, msg: $message',
    );

    final bool result = await _channel.invokeMethod('sendSms', {
      'phoneNumber': cleanPhone,
      'message': message,
      'subId': resolvedSubId,
      'messageId': messageId,
    });
    return result;
  }

  static Future<bool> scheduleCommandTimeout({
    required int commandId,
    required int panelId,
    required int deadlineAt,
  }) async {
    try {
      final dynamic result = await _channel.invokeMethod(
        'scheduleCommandTimeout',
        {'commandId': commandId, 'panelId': panelId, 'deadlineAt': deadlineAt},
      );
      return result == true;
    } catch (e) {
      debugPrint('[SimSmsService] scheduleCommandTimeout error: $e');
      return false;
    }
  }

  static Future<bool> cancelCommandTimeout(int panelId) async {
    try {
      final dynamic result = await _channel.invokeMethod(
        'cancelCommandTimeout',
        {'panelId': panelId},
      );
      return result == true;
    } catch (e) {
      debugPrint('[SimSmsService] cancelCommandTimeout error: $e');
      return false;
    }
  }

  static Future<bool> cancelCommandNotification(int commandId) async {
    try {
      final dynamic result = await _channel.invokeMethod(
        'cancelCommandNotification',
        {'commandId': commandId},
      );
      return result == true;
    } catch (e) {
      debugPrint('[SimSmsService] cancelCommandNotification error: $e');
      return false;
    }
  }
}
