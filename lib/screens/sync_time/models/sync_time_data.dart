class SyncTimeData {
  final String date;
  final String time;
  final int dayNumber;

  const SyncTimeData({
    required this.date,
    required this.time,
    required this.dayNumber,
  });

  String get payload => '$date,$time,$dayNumber';

  static SyncTimeData? tryParse(String value) {
    final parts = value.split(',');

    if (parts.length != 3) {
      return null;
    }

    final date = parts[0].trim();
    final time = parts[1].trim();
    final dayNumber = int.tryParse(parts[2].trim());

    if (date.isEmpty ||
        time.isEmpty ||
        dayNumber == null ||
        dayNumber < 1 ||
        dayNumber > 7) {
      return null;
    }

    return SyncTimeData(date: date, time: time, dayNumber: dayNumber);
  }
}
