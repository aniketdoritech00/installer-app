import 'package:di_cqur/core/utils/zone_fault.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ZoneFault', () {
    test('parses zone number, fault type, and description', () {
      final faults = ZoneFault.parseAll(
        'DIGITALS ALERT: Zone 2:Fault - Open -> System/Sensor Fault',
      );

      expect(faults, hasLength(1));
      expect(faults.single.zoneIndex, 2);
      expect(faults.single.type, 'OPEN');
      expect(faults.single.description, 'System/Sensor Fault');
      expect(
        faults.single.statusMessage,
        'Fault - OPEN -> System/Sensor Fault',
      );
    });

    test('parses all fault lines and ignores unrelated lines', () {
      final faults = ZoneFault.parseAll('''
DIGITALS ALERT:
Zone 2:Fault - Open -> System/Sensor Fault
Zone 4:Fault - Short -> System/Sensor Fault
Mains Power: Yes
''');

      expect(faults.map((fault) => fault.zoneIndex), [2, 4]);
      expect(faults.map((fault) => fault.type), ['OPEN', 'SHORT']);
    });

    test('recognizes saved fault status messages', () {
      expect(
        ZoneFault.typeFromStatusMessage('Fault - Short -> System/Sensor Fault'),
        'SHORT',
      );
      expect(ZoneFault.typeFromStatusMessage(''), isNull);
    });
  });
}
