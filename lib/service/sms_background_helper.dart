import 'package:another_telephony/telephony.dart';
import 'package:flutter/material.dart';
import '../utils/sms_router.dart';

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

