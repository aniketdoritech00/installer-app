
import 'package:di_cqur/model/sim_info_model.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../shared_preference/app_preferences.dart';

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

  /// Fetches active SIMs from native side and returns them as a list of [SimInfo].
  static Future<List<SimInfoModel>> getSimList() async {
    try {
      // 🔹 Check for phone permission before fetching SIM list
      if (!await Permission.phone.isGranted) {
        await Permission.phone.request();
      }

      final List<dynamic> rawResult = await _channel.invokeMethod('getSimList');


      final List<SimInfoModel> simList = rawResult
          .map((e) => SimInfoModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();

      print(" get SIM list: ${simList.length}");
      return simList;
    } on PlatformException catch (e) {
      print("Permission Denied! यूज़र ने परमिशन नहीं दी।");
      return [];
    } catch (e, stackTrace) {
      print("Failed to get SIM list: $stackTrace");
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

    final resolvedSubId = subId ?? await AppPreferences.getSelectedSubId();
    print('subId: => $resolvedSubId');
    if (resolvedSubId == null) {
      throw StateError('No SIM selected. Ask the user to select a SIM first.');
    }

    final messageId = DateTime.now().microsecondsSinceEpoch.toString();
    if (statusListener != null) {
      _listeners[messageId] = statusListener;
    }

    final bool result = await _channel.invokeMethod('sendSms', {
      'phoneNumber': phoneNumber,
      'message': message,
      'subId': resolvedSubId,
      'messageId': messageId,
    });
    return result;
  }
}
