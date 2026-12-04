import 'package:di_cqur/core/utils/sms_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('detectSmsCategory', () {
    test(
      'classifies screenshot-format alarm with health keywords as an alarm event',
      () {
        const sms = '''
DIGITALS ALERT:
05.05.2026 16:51:34
Zone 1:Alarm -> Sensor Alarm
Mains Power: Yes
Battery: OK
Hooter: Close
''';

        expect(detectSmsCategory(sms), SmsCategory.alarmEvent);
      },
    );

    test('classifies DIGITALS alarm line from the screenshot format', () {
      const sms = '''
DIGITALS ALERT:
05.05.2026 16:51:34
DIGITALS:Alarm -> Sensor Alarm
''';

      expect(detectSmsCategory(sms), SmsCategory.alarmEvent);
    });

    test('classifies operator system/sensor fault as an alarm event', () {
      const sms = '''
DIGITALS ALERT:
29.10.2026 15:17:38
Operator02 :Alarm ->System/Sensor Fault
''';

      expect(detectSmsCategory(sms), SmsCategory.alarmEvent);
    });

    test('classifies inline Zone Open and Short faults as alarm events', () {
      expect(
        detectSmsCategory(
          'DIGITALS ALERT: Zone 2:Fault - Open -> System/Sensor Fault',
        ),
        SmsCategory.alarmEvent,
      );
      expect(
        detectSmsCategory(
          'DIGITALS ALERT: Zone 4:Fault - Short -> System/Sensor Fault',
        ),
        SmsCategory.alarmEvent,
      );
    });

    test('classifies multiple zone faults in one SMS as an alarm event', () {
      const sms = '''
DIGITALS ALERT:
Zone 2:Fault - Open -> System/Sensor Fault
Zone 4:Fault - Short -> System/Sensor Fault
''';

      expect(detectSmsCategory(sms), SmsCategory.alarmEvent);
    });

    test('classifies zone fire system alarm without a timestamp', () {
      const sms = '''
DIGITALS ALERT:
ZONE 1:Alarm - Fire -> SYSTEM ALARM
''';

      expect(detectSmsCategory(sms), SmsCategory.alarmEvent);
    });

    test(
      'classifies fire system alarm with a dynamic operator without timestamp',
      () {
        const sms = '''
DIGITALS ALERT:
ANUJ:Alarm - Fire -> System Alarm
''';

        expect(detectSmsCategory(sms), SmsCategory.alarmEvent);
      },
    );

    test('classifies system alarm telegram format without arrow', () {
      const sms = '''
DIGITALS ALERT:
SYSTEM 2603250141 22.05.26 15:04:18 Alarm,Ext.Zone:1/4
''';

      expect(detectSmsCategory(sms), SmsCategory.alarmEvent);
    });

    test('does not classify health status zone readings as alarms', () {
      const sms = '''
DIGITALS ALERT:
Mains Power: Yes
Battery: OK
Hooter: Close
Zone 1: Fire
RF Alarm: Open
''';

      expect(detectSmsCategory(sms), SmsCategory.healthStatus);
    });

    test('keeps panel reset messages in the reset flow', () {
      expect(
        detectSmsCategory('DIGITALS ALERT: SYSTEM RESET'),
        SmsCategory.alarmEvent,
      );
    });

    test('keeps normal alarm fields in health reports as health status', () {
      const sms = '''
Mains Power: Yes
Battery: OK
Hooter: Close
Wired Alarm: Normal
RF Alarm: None
Fire System: Normal
''';

      expect(detectSmsCategory(sms), SmsCategory.healthStatus);
    });

    test('keeps normal health report with DIGITALS ALERT header as health', () {
      const sms = '''
DIGITALS ALERT:
Mains Power: Yes
Battery: OK
Hooter: Normal
Wired Alarm: Normal
''';

      expect(detectSmsCategory(sms), SmsCategory.healthStatus);
    });

    test('classifies configuration changes before alarm detection', () {
      expect(
        detectSmsCategory('Alarm Time Changed: 30 seconds'),
        SmsCategory.configurationChange,
      );
    });

    test(
      'does not classify TEST USP echo or user payload without DIGITALS ALERT as panelUserData',
      () {
        expect(detectSmsCategory('TEST USP 00'), SmsCategory.unknown);
        expect(
          detectSmsCategory(
            '00,Admin,7337550140,1,1%User,8127253679,1,1%User,8005207955,1,1%User,,3,1%User,,3,1%',
          ),
          SmsCategory.unknown,
        );
      },
    );

    test('classifies DIGITALS ALERT panel user response as panelUserData', () {
      const sms = '''
DIGITALS ALERT:
00,Admin,7337550140,1,1%User,8127253679,1,1%User,8005207955,1,1%User,,3,1%User,,3,1%
''';

      expect(detectSmsCategory(sms), SmsCategory.panelUserData);
    });
  });
}
