import 'package:di_cqur/core/constants/app_enums.dart';

class AppSingleton {
  AppSingleton._internal();

  static final AppSingleton _instance = AppSingleton._internal();

  factory AppSingleton() => _instance;
  static final String deleteDeviceTitle = 'Delete Device';
  static final String editDeviceTitle = 'Update Device';
  static final String addDeviceTitle = 'Add Device';

  static PanelType panelType = PanelType.guardNg;
  static bool isFireGuard = false;
}
