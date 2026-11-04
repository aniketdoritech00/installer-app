import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/health/health_details/cubits/health_details_cubit.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDeviceStatusRepository extends DeviceStatusRepository {
  _FakeDeviceStatusRepository(this.status);

  final DeviceStatus status;

  @override
  Future<DeviceStatus?> getLatestByPhone(String phoneNo) async => status;
}

class _FakeSiteRepository extends SiteRepository {
  @override
  Future<SiteMasterModel?> getByPhone(String phone) async => null;
}

DeviceStatus _status(String receivedAt) => DeviceStatus(
  phoneNo: '1234567890',
  mainsPower: 'Yes',
  solarPower: '',
  battery: 'OK',
  signal: '',
  systemStatus: 'Normal',
  wiredStatus: '',
  rfStatus: '',
  wiredAlarm: '',
  rfAlarm: '',
  extAlarm: '',
  receivedAt: receivedAt,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'clears restored health loader when response arrived while app was closed',
    () async {
      SharedPreferences.setMockInitialValues({});
      await AppPreferences.init();

      const phone = '1234567890';
      final requestTime = DateTime.now().subtract(const Duration(seconds: 30));
      final receivedAt = DateTime.now();
      await AppPreferences.put(
        'health_req_start_$phone',
        requestTime.millisecondsSinceEpoch,
      );
      final response = _status(receivedAt.toIso8601String());

      final cubit = HealthDetailsCubit(
        repository: _FakeDeviceStatusRepository(response),
        siteRepository: _FakeSiteRepository(),
      );

      await cubit.initialize(phoneNo: phone, initialDevice: response);

      expect(cubit.state.isHealthLoading, isFalse);
      expect(cubit.state.remainingHealthSeconds, 0);
      expect(await AppPreferences.get('health_req_start_$phone', 0), 0);

      await cubit.close();
    },
  );
}
