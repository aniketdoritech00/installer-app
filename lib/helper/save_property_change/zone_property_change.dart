import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:flutter/material.dart';

import '../../shared_preference/control_status_prefs.dart';

class ZonePropertyChange {
  final ControlStatusPrefs _prefs = ControlStatusPrefs.instance;
  Future<void> zonePropertyChangeFun(
    String body,
    String phone, {
    ControlCubit? controlCubit,
  }) async {
    try {
      _prefs.savePropertyString(body);
      if (controlCubit != null) {
        print("Refreshing UI via cubit.loadAll()");
        await controlCubit.loadPropertyChange();
      } else {
        print(" Cubit is null (probably background SMS)");
      }
    } catch (e, stack) {
      print(" Error in healthStatus(): $e");
      print(stack);
    }
  }
}
