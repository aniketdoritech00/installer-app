import 'package:di_cqur/data/models/common_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:intl/intl.dart';

import 'app_exports.dart';

class AppUtils {
  AppUtils._();

  static bool get isUser => AppEnums.userRole == UserRole.user;

  static bool get isAdmin => AppEnums.userRole == UserRole.admin;

  static UserRole get userRole => AppEnums.userRole;

  static DeviceStatus getLatestByPhone({
    required List<DeviceStatus> statuses,
    required String phoneNumber,
  }) {
    final cleanedPhone = cleanPhoneNumber(phoneNumber);
    if (cleanedPhone.isEmpty) return DeviceStatus.empty();
    DeviceStatus? latest;
    for (final status in statuses) {
      if (cleanPhoneNumber(status.phoneNo) != cleanedPhone) continue;

      if (latest == null ||
          status.receivedAt.compareTo(latest.receivedAt) > 0) {
        latest = status;
      }
    }

    return latest ?? DeviceStatus.empty();
  }

  static Map<String, DeviceStatus> latestByPhone(List<DeviceStatus> statuses) {
    final result = <String, DeviceStatus>{};

    for (final status in statuses) {
      final phone = cleanPhoneNumber(status.phoneNo);
      if (phone.isEmpty) continue;
      final existing = result[phone];
      if (existing == null ||
          status.receivedAt.compareTo(existing.receivedAt) > 0) {
        result[phone] = status;
      }
    }

    return result;
  }

  static String cleanSystemStatus(String? status) {
    if (status == null || status.trim().isEmpty) return '';
    var value = status.trim();
    value = value.replaceFirst(
      RegExp(r'^system\s*[:\-_]?\s*', caseSensitive: false),
      '',
    );

    if (value.isEmpty) return '';

    final lower = value.toLowerCase();

    if (AppSingleton.isFireGuard) {
      if (lower.contains('arm') || lower.contains('disarm')) {
        return 'Normal';
      }
      if (lower.contains('fire')) return 'Fire';
      if (lower.contains('short')) return 'Short';
      if (lower.contains('isolate')) return 'Isolate';
      if (lower.contains('normal')) return 'Normal';
    }

    if (lower.startsWith('armed')) {
      return 'Armed${value.substring(5)}';
    }

    if (lower.startsWith('disarmed')) {
      return 'Disarmed${value.substring(8)}';
    }

    return value;
  }

  static String cleanSystemStatusBody(String? status) {
    if (status == null || status.trim().isEmpty) {
      return '';
    }
    final value = status.trim().toUpperCase();

    final systemArmedRegex = RegExp(
      r'SYSTEM\s*[:\-]?\s*ARMED',
      caseSensitive: false,
    );
    final systemDisarmedRegex = RegExp(
      r'SYSTEM\s*[:\-]?\s*DISARMED',
      caseSensitive: false,
    );

    if (systemDisarmedRegex.hasMatch(value)) {
      return 'DISARMED';
    }
    if (systemArmedRegex.hasMatch(value)) {
      return 'ARMED';
    }

    if (value.contains('DISARMED') || value.contains('DISARM')) {
      return 'DISARMED';
    }

    if (value.contains('ARMED') || value.contains('ARM')) {
      return 'ARMED';
    }

    if (value.contains('PANIC')) {
      return 'PANIC';
    }

    if (value.contains('RESET')) {
      return 'RESET';
    }

    return value;
  }

  static String formatReceivedAt(String value) {
    final date = DateTime.tryParse(value);

    if (date == null) return value;

    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();

    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  static bool hasReceivedStatus(DeviceStatus? device) {
    if (device == null) return false;
    if (device.phoneNo.isEmpty) return false;
    if (device.receivedAt == "NA" || device.receivedAt.isEmpty) return false;
    if ((device.mainsPower == "NA" || device.mainsPower.isEmpty) &&
        (device.battery == "NA" || device.battery.isEmpty) &&
        device.systemStatus.isEmpty &&
        device.fireSystem.isEmpty) {
      return false;
    }
    return true;
  }

  static bool isFireGuardDeviceHealthy(DeviceStatus device) {
    if (!hasReceivedStatus(device)) return false;

    final mains = device.mainsPower.trim().toUpperCase();
    if (mains == 'NO' || mains == 'FAIL' || mains == 'OFF') return false;

    final wired = device.wiredZone.trim().toUpperCase();
    if (wired.contains('F') || wired.contains('S') || wired.contains('I')) {
      return false;
    }

    final rf = device.rfZone.trim().toUpperCase();
    if (rf.contains('F') || rf.contains('S') || rf.contains('I')) return false;

    final sys = '${device.systemStatus} ${device.fireSystem}'
        .trim()
        .toUpperCase();
    if (sys.contains('ALARM') ||
        sys.contains('FIRE') ||
        sys.contains('PANIC') ||
        sys.contains('FAIL')) {
      return false;
    }

    final bat = device.battery.trim().toUpperCase();
    if (bat.contains('LOW') || bat.contains('FAIL')) return false;

    return true;
  }

  static SystemStatusInfo getFireGuardHealthInfo(DeviceStatus device) {
    if (!hasReceivedStatus(device)) {
      return const SystemStatusInfo(
        label: 'Unknown',
        color: Colors.grey,
        icon: Icons.help_outline_rounded,
        description: 'Health status unknown',
      );
    }

    final isHealthy = isFireGuardDeviceHealthy(device);

    if (isHealthy) {
      return const SystemStatusInfo(
        label: 'Healthy',
        color: Colors.green,
        icon: Icons.check_circle_rounded,
        description: 'Panel health normal',
      );
    } else {
      return const SystemStatusInfo(
        label: 'Unhealthy',
        color: Colors.redAccent,
        icon: Icons.gpp_bad_rounded,
        description: 'Attention required',
      );
    }
  }

  static SystemStatusInfo getSystemStatusInfo(
    String? status,
    String panelType, {
    DeviceStatus? device,
  }) {
    final isFire = isFireGuard(panelType);

    if (isFire && device != null) return getFireGuardHealthInfo(device);

    final systemValue = cleanSystemStatusBody(status).toUpperCase();
    final wiredValue = cleanSystemStatusBody(device?.wiredStatus).toUpperCase();
    hasArmState(String value) => value == 'ARMED' || value == 'DISARMED';
    final value = hasArmState(systemValue)
        ? systemValue
        : hasArmState(wiredValue)
        ? wiredValue
        : systemValue;
    if (value.isEmpty || value == 'UNKNOWN' || value == 'NA') {
      return const SystemStatusInfo(
        label: 'Unknown',
        color: Colors.grey,
        icon: Icons.help_outline_rounded,
        description: 'Status unknown',
      );
    }
    if (value.contains('PANIC')) {
      return const SystemStatusInfo(
        label: 'Panic',
        color: Colors.deepOrangeAccent,
        icon: Icons.warning_rounded,
        description: 'Panic emergency active',
      );
    }

    if (value.contains('FIRE')) {
      return const SystemStatusInfo(
        label: 'Fire',
        color: Colors.redAccent,
        icon: Icons.local_fire_department_rounded,
        description: 'Fire alarm active',
      );
    }

    if (value.contains('ALARM')) {
      return SystemStatusInfo(
        label: isFire ? 'Fire' : 'Alarm',
        color: Colors.redAccent,
        icon: Icons.warning_amber_rounded,
        description: 'Alarm active',
      );
    }

    if (isFire) {
      if (value.contains('NORMAL') ||
          value.contains('HEALTH OK') ||
          value.contains('OK') ||
          value.contains('HEALTHY')) {
        return const SystemStatusInfo(
          label: 'Healthy',
          color: Colors.green,
          icon: Icons.check_circle_rounded,
          description: 'Panel health normal',
        );
      }
      if (value.isNotEmpty) {
        return SystemStatusInfo(
          label: AppUtils.firstLatterCapitalize(value),
          color: Colors.green,
          icon: Icons.shield_rounded,
          description: 'Panel health status',
        );
      }
      return const SystemStatusInfo(
        label: 'Unknown',
        color: Colors.grey,
        icon: Icons.help_outline_rounded,
        description: 'Status unknown',
      );
    }

    if (value.contains('DISARMED') ||
        value.contains('DISARM') ||
        value.contains('RESET')) {
      return const SystemStatusInfo(
        label: 'Disarmed',
        color: Colors.redAccent,
        icon: Icons.lock_open_rounded,
        description: 'System is disarmed',
      );
    }

    if (value.contains('ARMED') || value.contains('ARM')) {
      return const SystemStatusInfo(
        label: 'Armed',
        color: Colors.green,
        icon: Icons.lock_rounded,
        description: 'System is armed',
      );
    }

    if (value.isNotEmpty) {
      return SystemStatusInfo(
        label: AppUtils.firstLatterCapitalize(value),
        color: Colors.green,
        icon: Icons.shield_rounded,
        description: 'System status',
      );
    }

    return const SystemStatusInfo(
      label: 'Unknown',
      color: Colors.grey,
      icon: Icons.help_outline_rounded,
      description: 'Status unknown',
    );
  }

  static DeviceStatusInfo getDeviceStatusInfo(DeviceStatus device) {
    final battery = device.battery.toLowerCase();
    final mains = device.mainsPower.toLowerCase();
    final status = device.systemStatus.toLowerCase();

    if (battery.contains('low')) {
      return const DeviceStatusInfo(
        label: 'Critical',
        color: Colors.red,
        description: 'Battery is low',
        icon: Icons.battery_alert_rounded,
      );
    }

    if (!mains.contains('yes') && !mains.contains('available')) {
      if (device.mainsPower == "NA") {
        return const DeviceStatusInfo(
          label: 'Offline',
          color: Colors.grey,
          description: 'No data',
          icon: Icons.cloud_off_rounded,
        );
      }
      return const DeviceStatusInfo(
        label: 'Moderate',
        color: Colors.orange,
        description: 'Running on backup power',
        icon: Icons.power_off_rounded,
      );
    }

    if (status.contains('panic') || status.contains('alarm')) {
      return const DeviceStatusInfo(
        label: 'Unhealthy',
        color: Colors.red,
        description: 'System Emergency',
        icon: Icons.warning_rounded,
      );
    }

    return const DeviceStatusInfo(
      label: 'Healthy',
      color: Colors.green,
      description: 'System operating normally',
      icon: Icons.health_and_safety_rounded,
    );
  }

  static Map<String, String> formatDateTimeSeparate(String dateTimeString) {
    try {
      final dateTime = DateTime.parse(dateTimeString);
      final date = DateFormat('yyyy-MM-dd').format(dateTime);
      final time = DateFormat('HH:mm:ss').format(dateTime);
      return {'date': date, 'time': time};
    } catch (e) {
      return {'date': '', 'time': ''};
    }
  }

  static String formatDateOnly(String dateTimeString) {
    try {
      final dateTime = DateTime.parse(dateTimeString);
      return DateFormat('dd-MM-yyyy').format(dateTime);
    } catch (e) {
      return '';
    }
  }

  static String formatMobileNumber(String number) {
    String mobile = number.replaceAll(RegExp(r'[\s\-()]'), '');

    if (mobile.startsWith('+91')) {
      mobile = mobile.substring(3);
    } else if (mobile.startsWith('91') && mobile.length >= 12) {
      mobile = mobile.substring(2);
    }

    return mobile;
  }

  static String cleanPhoneNumber(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';

    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      final stripped = digits.substring(2);
      if (stripped.length >= 10) {
        return stripped;
      }
    }

    return digits;
  }

  static String deviceLogo(String panelType) {
    final String logoAsset = panelType.toLowerCase().contains('fire guard')
        ? AppAssets.fireNgLogo
        : AppAssets.guardNgLogo;
    return logoAsset;
  }

  static void deviceType(String panelType) {
    if (panelType.toLowerCase().contains('fire guard')) {
      AppSingleton.panelType = PanelType.fireGuard;
    } else {
      AppSingleton.panelType = PanelType.guardNg;
    }
  }

  static bool isFireGuard(String? panelType) {
    if ((panelType ?? '').toLowerCase().contains('fire guard')) {
      return true;
    } else {
      return false;
    }
  }

  static String firstLatterCapitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  static bool isValidCoordinates(double? latitude, double? longitude) {
    if (latitude == null || longitude == null) {
      return false;
    }

    if (!latitude.isFinite || !longitude.isFinite) {
      return false;
    }

    if (latitude < -90 || latitude > 90) {
      return false;
    }

    if (longitude < -180 || longitude > 180) {
      return false;
    }

    if (latitude == 0.0 && longitude == 0.0) {
      return false;
    }

    return true;
  }
}
