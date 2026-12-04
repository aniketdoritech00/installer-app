import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:di_cqur/core/utils/sms_router.dart';

Future<void> processNativeBackgroundSms(String body, String phone) async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await AppPreferences.init();
  } catch (e) {
    debugPrint("Background SharedPreferences init failed: $e");
  }

  try {
    debugPrint("Native Background: Processing SMS from $phone");
    await processIncomingSms(body, phone, isBackground: true);
    debugPrint("Native Background: Successfully processed SMS from $phone");
  } catch (e, stack) {
    debugPrint("Native Background: SMS process failed: $e");
    debugPrint(stack.toString());
  }
}
