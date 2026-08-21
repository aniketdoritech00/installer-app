import 'app_exports.dart';
import '../db/db_model/device_status_model.dart';
import 'country_code_cleaner.dart';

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

    final value = status.trim();

    if (value.toUpperCase().startsWith('ARMED')) {
      return 'Armed';
    }

    if (value.toUpperCase().startsWith('DISARMED')) {
      return 'Disarmed';
    }

    if (value.toUpperCase().startsWith('PANIC')) {
      return 'Panic';
    }

    if (value.toUpperCase().startsWith('RESET')) {
      return 'Reset';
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
}
