import 'package:another_telephony/telephony.dart';
import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:flutter/material.dart';
import '../utils/sms_router.dart';

@pragma('vm:entry-point')
void backgroundMessageHandler(SmsMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();

  // CRITICAL: Initialize SharedPreferences for the background isolate
  try {
    await AppPreferences.init();
  } catch (e) {
    print("Background SharedPreferences init failed: $e");
  }

  if (message.body == null) return;

  final body = message.body!;
  final phone = message.address!;
  try {
    debugPrint("Background Isolate: Processing SMS from $phone");
    await processIncomingSms(body, phone, isBackground: true);
    debugPrint("Background Isolate: Successfully processed SMS from $phone");
  } catch (e, stack) {
    debugPrint("Background Isolate: SMS process failed: $e");
    debugPrint(stack.toString());
  }
}
