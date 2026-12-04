import 'package:di_cqur/core/constants/app_singleton.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/health/health_dashboard/widgets/health_overview_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'shows all Fire Guard overview widgets when isFireGuard is true even if AppSingleton.isFireGuard is false',
    (tester) async {
      AppSingleton.isFireGuard = false;

      const device = DeviceStatus(
        phoneNo: '1234567890',
        mainsPower: 'Yes',
        solarPower: 'No',
        battery: 'OK',
        signal: 'Strong',
        systemStatus: 'Normal',
        silenceStatus: 'No',
        hooterStatus: 'Open',
        fireSystem: 'Normal',
        wiredZone: 'ONNN',
        rfZone: 'NNNN',
        wiredStatus: '',
        rfStatus: '',
        wiredAlarm: '',
        rfAlarm: '',
        extAlarm: '',
        receivedAt: '2026-12-02T10:00:00.000',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HealthOverviewWidget(
                scheme: ColorScheme.fromSeed(seedColor: Colors.blue),
                device: device,
                isFireGuard: true,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      for (final title in [
        'Main Power',
        'Solar Power',
        'Battery',
        'Signal',
        'System',
        'Silence',
        'Hooter',
        'Wired Zone',
        'RF Zone',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('Wired System'), findsNothing);
    },
  );
}
