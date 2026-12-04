import 'package:di_cqur/core/utils/sms_detector.dart';
import 'package:di_cqur/core/utils/sms_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const hooterOpenMessages = [
    'DIGITALS ALERT:\nHooter Open -> System/Sensor\nFault',
    'DIGITALS ALERT:\nSYSTEM 2603250141 21.05.26\n17:30:11 OpenHooter : Open',
    'DIGITALS ALERT:\nOPEN HOOTER',
  ];

  for (final message in hooterOpenMessages) {
    test('parses hooter as Open and routes it as health status: $message', () {
      expect(detectSmsCategory(message), SmsCategory.healthStatus);
      expect(
        SmsParser.parseSmsResponse(1, '+10000000000', message).hooterStatus,
        'Open',
      );
      final status = SmsParser.parseSmsResponse(1, '+10000000000', message);
      expect(status.systemStatus, isEmpty);
      expect(status.mainsPower, isEmpty);
      expect(status.battery, isEmpty);
      expect(status.fireSystem, isEmpty);
    });
  }

  test('system reset reports the hooter as normal', () {
    final status = SmsParser.parseSmsResponse(
      1,
      '+10000000000',
      'DIGITALS ALERT:\nSYSTEM RESET',
    );

    expect(status.hooterStatus, 'Normal');
    expect(status.systemStatus, isEmpty);
    expect(status.mainsPower, isEmpty);
    expect(status.fireSystem, isEmpty);
    expect(status.wiredStatus, isEmpty);
    expect(status.rfStatus, isEmpty);
  });
}
