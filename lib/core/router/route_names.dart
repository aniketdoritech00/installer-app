class AppRouteNames {
  static const String splash = 'splash';
  static const String passcode = 'passcode';
  static const String authGateway = 'authGateway';
  static const String biometricAuth = 'biometricAuth';
  static const String userRegister = 'userRegister';

  // Shell Tabs
  static const String dashboard = 'dashboard';
  static const String devices = 'devices';
  static const String alarms = 'alarms';
  static const String health = 'health';
  static const String settings = 'settings';

  // Devices & Site Settings Subroutes
  static const String addDevice = 'addDevice';
  static const String control = 'control';
  static const String siteSettings = 'siteSettings';
  static const String zoneSettings = 'zoneSettings';
  static const String panelUsers = 'panelUsers';
  static const String penalUser = 'penalUser';
  static const String dialSettings = 'dialSettings';
  static const String protectionMode = 'protectionMode';
  static const String changePasscode = 'changePasscode';
  static const String switchControl = 'switchControl';
  static const String alarmTime = 'alarmTime';
  static const String delayTime = 'delayTime';

  // Settings Nested Subroutes
  static const String auditLogs = 'auditLogs';
  static const String commandLogs = 'commandLogs';
  static const String syncTime = 'syncTime';
  static const String disabledDevices = 'disabledDevices';
  static String deviceSettings = 'deviceSettings';
  static const String userForm = 'userForm';
  static const String siteAlarmsDetail = 'siteAlarmsDetail';
}

class AppRoutePaths {
  static const String splash = '/';
  static const String passcode = '/passcode';
  static const String authGateway = '/auth-gateway';
  static const String biometricAuth = '/biometric-auth';
  static const String userRegister = '/user-register';

  // Shell Tabs
  static const String devices = '/devices';
  static const String alarms = '/alarms';
  static const String health = '/health';
  static const String settings = '/settings';

  // Subpaths
  static const String addDevice = 'add';
  static const String control = 'control';
  static const String siteSettings = 'site-settings';
  static const String zoneSettings = 'zones';
  static const String panelUsers = 'panel-users';
  static const String penalUser = 'penal-user';
  static const String dialSettings = 'dial-settings';
  static const String protectionMode = 'protection-mode';
  static const String changePasscode = 'change-passcode';
  static const String switchControl = 'switch-control';
  static const String alarmTime = 'alarm-time';
  static const String delayTime = 'delay-time';

  static const String auditLogs = 'audit-logs';
  static const String commandLogs = 'command-logs';
  static const String syncTime = 'sync-time';
  static const String disabledDevices = 'disabled-devices';
  static const String deviceSettings = 'device-settings';
  static const String userForm = 'user-form';
  static const String siteAlarmsDetail = 'site-alarms-detail';
}
