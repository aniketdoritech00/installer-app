class AppEnums {
  AppEnums._();

  // =============================================================
  // APP STATUS
  // =============================================================

  static const AppStatus appStatus = AppStatus.initial;

  // =============================================================
  // MESSAGE TYPE
  // =============================================================

  static const MessageType messageType = MessageType.text;

  // =============================================================
  // USER ROLE
  // =============================================================

  static const UserRole userRole = UserRole.user;

  // =============================================================
  // NETWORK STATUS
  // =============================================================

  static const NetworkStatus networkStatus = NetworkStatus.connected;

  // =============================================================
  // REQUEST STATUS
  // =============================================================

  static const RequestStatus requestStatus = RequestStatus.idle;

  // =============================================================
  // PERMISSION STATUS
  // =============================================================

  static const PermissionStatusType permissionStatus =
      PermissionStatusType.granted;

  // =============================================================
  // THEME TYPE
  // =============================================================

  static const ThemeType themeType = ThemeType.system;
}

// ===============================================================
// ENUM DEFINITIONS
// ===============================================================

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
