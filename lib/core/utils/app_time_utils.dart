import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:intl/intl.dart';

abstract class AppDateTimeUtils {
  /// Safely parses ISO String or date format strings into a DateTime object
  static DateTime? parseDateTime(String? dateTimeString) {
    if (dateTimeString == null ||
        dateTimeString.trim().isEmpty ||
        dateTimeString == 'NA') {
      return null;
    }
    try {
      return DateTime.parse(dateTimeString).toLocal();
    } catch (_) {
      return null;
    }
  }

  /// 1. Relative Time (Best for UI Cards / Feed Updates)
  /// Outputs: "Just now", "5m ago", "2h ago", "Yesterday", or "09 Sep 2026"
  static String formatRelative(
    String? dateTimeString, {
    String fallback = 'No data',
  }) {
    safePrint('update time => $dateTimeString');
    final date = parseDateTime(dateTimeString);
    if (date == null) return fallback;

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 45) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24 && date.day == now.day) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1 ||
        (now.day - date.day == 1 && difference.inHours < 48)) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return DateFormat('EEEE').format(date); // e.g., "Monday"
    } else if (date.year == now.year) {
      return DateFormat('dd MMM').format(date); // e.g., "09 Sep"
    } else {
      return DateFormat('dd MMM yyyy').format(date); // e.g., "09 Sep 2026"
    }
  }

  /// 2. Clean Modern Date Only
  /// Outputs: "09 Sep, 2026" or "Today"
  static String formatDateModern(
    String? dateTimeString, {
    String fallback = 'N/A',
  }) {
    final date = parseDateTime(dateTimeString);
    if (date == null) return fallback;

    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'Today';
    }

    return DateFormat('dd MMM, yyyy').format(date);
  }

  /// 3. Modern Date & Time Combined
  /// Outputs: "Today at 02:30 PM" or "09 Sep, 2026 at 02:30 PM"
  static String formatDateTimeModern(
    String? dateTimeString, {
    String fallback = 'N/A',
  }) {
    final date = parseDateTime(dateTimeString);
    if (date == null) return fallback;

    final time = DateFormat('hh:mm a').format(date);
    final now = DateTime.now();

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'Today at $time';
    } else if (now.difference(date).inDays == 1 || (now.day - date.day == 1)) {
      return 'Yesterday at $time';
    }

    final formattedDate = DateFormat('dd MMM, yyyy').format(date);
    return '$formattedDate at $time';
  }

  /// 4. Standard Clean Date Only
  /// Outputs: "09-09-2026"
  static String formatDateOnly(String? dateTimeString, {String fallback = ''}) {
    final date = parseDateTime(dateTimeString);
    if (date == null) return fallback;
    return DateFormat('dd-MM-yyyy').format(date);
  }

  /// 5. Standard Time Only
  /// Outputs: "02:30 PM"
  static String formatTimeOnly(String? dateTimeString, {String fallback = ''}) {
    final date = parseDateTime(dateTimeString);
    if (date == null) return fallback;
    return DateFormat('hh:mm a').format(date);
  }
}
