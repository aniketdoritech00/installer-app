import 'package:flutter/foundation.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/core/preferences/control_status_prefs.dart';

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
        debugPrint("Refreshing UI via cubit.loadAll()");
        await controlCubit.loadPropertyChange();
      } else {
        debugPrint(" Cubit is null (probably background SMS)");
      }
    } catch (e, stack) {
      debugPrint(" Error in healthStatus(): $e");
      debugPrint(stack.toString());
    }
  }
}
