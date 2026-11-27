import 'package:di_cqur/core/utils/alarm_zone_descriptor.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlarmZoneDescriptor.parse', () {
    test('parses internal zone labels and zone numbers', () {
      final numberedZone = AlarmZoneDescriptor.parse(
        'DIGITALS ALERT:\nZone 1:Alarm - Fire -> System Alarm',
      );
      final customZone = AlarmZoneDescriptor.parse(
        'DIGITALS ALERT:\nANUJ:Alarm - Fire -> System Alarm',
      );

      expect(numberedZone?.label, 'Zone 1');
      expect(numberedZone?.zoneIndex, 1);
      expect(numberedZone?.isExternal, isFalse);
      expect(customZone?.label, 'ANUJ');
      expect(customZone?.zoneIndex, isNull);
    });

    test('parses ExtZone label as an external zone', () {
      final descriptor = AlarmZoneDescriptor.parse(
        'DIGITALS ALERT:\nExtZone010:Alarm - Fire -> System Alarm',
      );

      expect(descriptor?.label, 'Zone010');
      expect(descriptor?.zoneIndex, isNull);
      expect(descriptor?.externalZoneIndex, 10);
    });

    test('parses Ext zone pair as inner zone and external zone', () {
      final descriptor = AlarmZoneDescriptor.parse(
        'DIGITALS ALERT:\nExt 1/3:Alarm - Fire -> System Alarm',
      );

      expect(descriptor?.label, 'Zone 1');
      expect(descriptor?.zoneIndex, 1);
      expect(descriptor?.externalZoneIndex, 3);
    });

    test('parses SYSTEM external telemetry format', () {
      final descriptor = AlarmZoneDescriptor.parse(
        'DIGITALS ALERT:\n'
        'SYSTEM 2603250141 22.05.26 15:04:18 Alarm,Ext.Zone:1/4',
      );

      expect(descriptor?.label, 'Zone 1');
      expect(descriptor?.zoneIndex, 1);
      expect(descriptor?.externalZoneIndex, 4);
    });
  });

  test('alarm model maps Ext pair to its internal and external zone', () {
    final alert = DigitalAlertModel.parse(
      'DIGITALS ALERT:\nExt 1/3:Alarm - Fire -> System Alarm',
      '+10000000000',
    );

    expect(alert.operator, 'Zone 1');
    expect(alert.eventType, 'Alarm - Fire');
    expect(alert.message, 'External Zone 3: System Alarm');
  });

  test('recovers external-zone descriptor from a persisted alarm row', () {
    final descriptor = AlarmZoneDescriptor.parseStoredAlert(
      operator: 'Zone 1',
      eventType: 'Alarm - Fire',
      message: 'External Zone 3: System Alarm',
    );

    expect(descriptor?.isExternal, isTrue);
    expect(descriptor?.zoneIndex, 1);
    expect(descriptor?.externalZoneIndex, 3);
    expect(descriptor?.label, 'Zone 1');
  });
}
