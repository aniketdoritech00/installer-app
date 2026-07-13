import 'dart:convert';

import 'package:another_telephony/telephony.dart';
import 'package:di_cqur/model/alarm_model.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repository/alarm_repository.dart';
import '../summy.dart';
import '../utils/sms_router.dart';
import 'alarm_vibration_ring.dart';

@pragma('vm:entry-point')
void backgroundMessageHandler(SmsMessage message) async{
  WidgetsFlutterBinding.ensureInitialized();
  // final AlarmStorageService alarmStorageService = AlarmStorageService();
  if (message.body == null) return;

  final body = message.body!;
  final phone = message.address!;
  try {

    await processIncomingSms(body, phone, isBackground: true);
    print("Background Listener body $body , $phone");

  } catch (e) {
    print("SMS parse failed: $e");
  }
}

