import 'package:intl/intl.dart';

Map<String, String> formatDateTimeSeparate(String dateTimeString) {
  try {
    final dateTime = DateTime.parse(dateTimeString);

    // Format date as YYYY-MM-DD
    final date = DateFormat('yyyy-MM-dd').format(dateTime);

    // Format time as HH:mm:ss (24-hour)
    final time = DateFormat('HH:mm:ss').format(dateTime);

    return {
      'date': date,
      'time': time,
    };
  } catch (e) {
    return {
      'date': '',
      'time': '',
    };
  }
}

String formatDateOnly(String dateTimeString) {
  try {
    final dateTime = DateTime.parse(dateTimeString);
    return DateFormat('dd-MM-yyyy').format(dateTime);
  } catch (e) {
    return '';
  }
}