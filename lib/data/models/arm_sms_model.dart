class DigitalAlertSms {
  final String title;
  final String body;
  final String status; // ← parsed directly

  DigitalAlertSms({
    required this.title,
    required this.body,
    required this.status,
  });

  @override
  String toString() {
    return 'DigitalAlertSms(title: $title, body: $body, status: $status)';
  }
}
class DigitalAlertSmsParser {
  static DigitalAlertSms parse(String sms) {
    final lines = sms
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final title = lines.isNotEmpty
        ? lines.first.replaceAll(':', '')
        : 'UNKNOWN';

    final body = lines.length > 1
        ? lines[1].replaceAll('.', '')
        : '';

    final status = _parseStatus(body);

    return DigitalAlertSms(
      title: title,
      body: body,
      status: status,
    );
  }

  static String _parseStatus(String body) {
    final text = body.toLowerCase();

    if (text.contains('armed')) return 'ARMED';
    if (text.contains('disarmed')) return 'DISARMED';
    if (text.contains('intrusion')) return 'INTRUSION';
    if (text.contains('power')) return 'POWER_FAILURE';

    return 'UNKNOWN';
  }
}
