import 'package:di_cqur/shared_preference/control_status_prefs.dart';

import '../core/app_preferences.dart';
import '../cubits/controls/controls_cubit.dart';

class DeviceControl {
  final ControlStatusPrefs _prefs = ControlStatusPrefs.instance;

  void deviceControlFun(String body, String phone, {ControlCubit? controlCubit}) async {
    // Save the SMS/control value to SharedPreferences
    // await _prefs.saveString(body);

    await AppPreferences.setSystemStatus(phone, body);
    print("Saved value to SharedPreferences: $body");

    // If cubit is passed (foreground), refresh the UI
    if (controlCubit != null) {
      print("Refreshing UI via cubit.loadStatus()");
      await controlCubit.loadStatus();  // Load status from SharedPreferences or backend
      print(" cubit.loadStatus() completed");
    } else {
      print("⚠ Cubit is null (probably background SMS)");
    }
  }
}