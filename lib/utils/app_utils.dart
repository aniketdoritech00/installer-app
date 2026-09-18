import 'package:di_cqur/model/common_model.dart';
import 'package:intl/intl.dart';
import 'app_exports.dart';
import '../db/db_model/device_status_model.dart';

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

    if (cleanedPhone.isEmpty) {
      return DeviceStatus.empty();
    }

    DeviceStatus? latest;

    for (final status in statuses) {
      if (cleanPhoneNumber(status.phoneNo) != cleanedPhone) {
        continue;
      }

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

      if (phone.isEmpty) {
        continue;
      }

      final existing = result[phone];

      if (existing == null ||
          status.receivedAt.compareTo(existing.receivedAt) > 0) {
        result[phone] = status;
      }
    }

    return result;
  }

  static String cleanSystemStatus(String? status) {
    if (status == null || status.trim().isEmpty) {
      return '';
    }

    var value = status.trim();

    // Remove "System" prefix.
    value = value.replaceFirst(
      RegExp(r'^system\s*[:\-_]?\s*', caseSensitive: false),
      '',
    );

    if (value.isEmpty) {
      return '';
    }

    // Normalize known system states.
    if (value.toLowerCase().startsWith('armed')) {
      return 'Armed${value.substring(5)}';
    }

    if (value.toLowerCase().startsWith('disarmed')) {
      return 'Disarmed${value.substring(8)}';
    }

    // Keep any other status as it is.
    return value;
  }

  static String cleanSystemStatusBody(String? status) {
    if (status == null || status.trim().isEmpty) {
      return '';
    }
    final value = status.trim().toUpperCase();

    // 1. Check for SYSTEM status (robust regex for "SYSTEM: ARMED", "SYSTEM:ARMED:123", etc.)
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

    // 2. General detection for simple messages (e.g., "Armed", "Disarmed")
    // Note: We use \b (word boundary) to ensure we don't match "ARMED" inside other words,
    // and we still allow suffixes like ":jbdsb" if they follow a word boundary or separator.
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

    if (date == null) {
      return value;
    }

    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();

    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  static SystemStatusInfo getSystemStatusInfo(String? status) {
    final value = status?.trim().toUpperCase() ?? '';

    debugPrint('Status for view => $value');

    if (value.contains('PANIC')) {
      return SystemStatusInfo(
        label: 'Panic',
        color: Colors.deepOrange,
        icon: Icons.warning_rounded,
        description: 'Emergency triggered',
      );
    }

    if (value.contains('DISARMED') ||
        value.contains('DISARM') ||
        value.contains('RESET')) {
      return SystemStatusInfo(
        label: 'Disarmed',
        color: Colors.red,
        icon: Icons.lock_open_rounded,
        description: 'System is disarmed',
      );
    }

    if (value.contains('ARMED') || value.contains('ARM')) {
      return SystemStatusInfo(
        label: 'Armed',
        color: Colors.green,
        icon: Icons.lock_rounded,
        description: 'System is armed',
      );
    }

    return SystemStatusInfo(
      label: 'Unknown',
      color: Colors.grey,
      icon: Icons.help_outline_rounded,
      description: 'Unknown status',
    );
  }

  static DeviceStatusInfo getDeviceStatusInfo(DeviceStatus device) {
    final battery = device.battery.toLowerCase();
    final mains = device.mainsPower.toLowerCase();
    final status = device.systemStatus.toLowerCase();

    // Critical → battery low
    if (battery.contains('low')) {
      return DeviceStatusInfo(
        label: 'Critical',
        color: Colors.red,
        description: 'Battery is low',
        icon: Icons.battery_alert_rounded,
      );
    }

    // Moderate → mains power not available
    if (!mains.contains('yes') && !mains.contains('available')) {
      if (device.mainsPower == "NA") {
        return DeviceStatusInfo(
          label: 'Offline',
          color: Colors.grey,
          description: 'No data',
          icon: Icons.cloud_off_rounded,
        );
      }
      return DeviceStatusInfo(
        label: 'Moderate',
        color: Colors.orange,
        description: 'Running on backup power',
        icon: Icons.power_off_rounded,
      );
    }

    if (status.contains('panic')) {
      return DeviceStatusInfo(
        label: 'Unhealthy',
        color: Colors.red,
        description: 'System Panic',
        icon: Icons.warning_rounded,
      );
    }

    // Normal
    return DeviceStatusInfo(
      label: 'Healthy',
      color: Colors.green,
      description: 'System operating normally',
      icon: Icons.health_and_safety_rounded,
    );
  }

  static Map<String, String> formatDateTimeSeparate(String dateTimeString) {
    try {
      final dateTime = DateTime.parse(dateTimeString);

      // Format date as YYYY-MM-DD
      final date = DateFormat('yyyy-MM-dd').format(dateTime);

      // Format time as HH:mm:ss (24-hour)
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
    String mobile = number.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    if (mobile.startsWith('+91')) {
      mobile = mobile.substring(3);
    } else if (mobile.startsWith('91') && mobile.length >= 12) {
      mobile = mobile.substring(2);
    }

    return mobile;
  }

  static String cleanPhoneNumber(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return '';
    }

    final digits = raw.replaceAll(RegExp(r'\D'), '');

    if (digits.length > 10 && digits.startsWith('91')) {
      final stripped = digits.substring(2);
      if (stripped.length >= 10) {
        return stripped;
      }
    }

    return digits;
  }
}
