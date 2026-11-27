class AppEnums {
  AppEnums._();

  static const AppStatus appStatus = AppStatus.initial;

  static const MessageType messageType = MessageType.text;

  static const UserRole userRole = UserRole.user;

  static const NetworkStatus networkStatus = NetworkStatus.connected;

  static const RequestStatus requestStatus = RequestStatus.idle;

  static const PermissionStatusType permissionStatus =
      PermissionStatusType.granted;

  static const ThemeType themeType = ThemeType.system;
}

enum AppStatus { initial, loading, success, error }

enum MessageType { text, image, video, audio, file, location }

enum UserRole { admin, user, guest }

enum NetworkStatus { connected, disconnected }

enum RequestStatus { idle, loading, success, failure }

enum PermissionStatusType { granted, denied, permanentlyDenied, restricted }

enum ThemeType { light, dark, system }

enum ConfigType {
  time,
  syncTime,
  delay,
  alarmTime,
  passcode,
  changePasscode,
  protectionMode,
  dialSettings,
}

enum PanelType { guardNg, fireGuard }
