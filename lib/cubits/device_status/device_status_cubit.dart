import 'package:di_cqur/db/db_model/device_status_model.dart';
import 'package:di_cqur/repository/zone_label_repo.dart';
import 'package:di_cqur/utils/app_exports.dart';
import '../../repository/device_status_log.dart';

part 'device_status_state.dart';

class DeviceStatusCubit extends Cubit<DeviceStatusState> {
  final DeviceStatusRepository repo = DeviceStatusRepository();
  final ZoneService _zoneService = ZoneService();
  List<DeviceStatus> list = [];

  DeviceStatusCubit() : super(DeviceStatusInitial());

  // Future<void> loadAll() async {
  //   emit(DeviceStatusLoading());
  //   try {
  //     final data = await repo.getAll();
  //     emit(DeviceStatusLoaded(data));
  //   } catch (e) {
  //     emit(DeviceStatusError(e.toString()));
  //   }
  // }
  Future<void> loadAll() async {
    print("DeviceStatusCubit.loadAll() called");

    emit(DeviceStatusLoading());

    try {
      final data = await repo.getAll();

      print("DB returned ${data.length} records");

      for (var item in data) {
        print("Status -> ${item.systemStatus} | ${item.phoneNo}");
      }
      // final List<DeviceStatus> data = [
      //   //  CRITICAL (Battery LOW)
      //   DeviceStatus(
      //     userId: 1,
      //     phoneNo: "92123461904",
      //     mainsPower: "YES",
      //     solarPower: "OK",
      //     battery: "LOW",
      //     signal: "GOOD",
      //     systemStatus: "ARMED",
      //     wiredAlarm: "OFF",
      //     rfAlarm: "OFF",
      //     extAlarm: "OFF",
      //     receivedAt: DateTime.now().toIso8601String(),
      //   ),
      //
      //   DeviceStatus(
      //     userId: 2,
      //     phoneNo: "92123461904",
      //     mainsPower: "YES",
      //     solarPower: "OK",
      //     battery: "LOW",
      //     signal: "FAIR",
      //     systemStatus: "DISARMED",
      //     wiredAlarm: "OFF",
      //     rfAlarm: "OFF",
      //     extAlarm: "OFF",
      //     receivedAt: DateTime.now().toIso8601String(),
      //   ),
      //
      //   // 🟠 MODERATE (Mains OFF)
      //   DeviceStatus(
      //     userId: 3,
      //     phoneNo: "92123461904",
      //     mainsPower: "NO",
      //     solarPower: "OK",
      //     battery: "GOOD",
      //     signal: "GOOD",
      //     systemStatus: "ARMED",
      //     wiredAlarm: "OFF",
      //     rfAlarm: "OFF",
      //     extAlarm: "OFF",
      //     receivedAt: DateTime.now().toIso8601String(),
      //   ),
      //
      //   DeviceStatus(
      //     userId: 4,
      //     phoneNo: "92123461904",
      //     mainsPower: "OFF",
      //     solarPower: "OK",
      //     battery: "GOOD",
      //     signal: "FAIR",
      //     systemStatus: "DISARMED",
      //     wiredAlarm: "OFF",
      //     rfAlarm: "OFF",
      //     extAlarm: "OFF",
      //     receivedAt: DateTime.now().toIso8601String(),
      //   ),
      //
      //   // 🟢 NORMAL
      //   DeviceStatus(
      //     userId: 5,
      //     phoneNo: "92123461904",
      //     mainsPower: "YES",
      //     solarPower: "OK",
      //     battery: "GOOD",
      //     signal: "EXCELLENT",
      //     systemStatus: "ARMED",
      //     wiredAlarm: "OFF",
      //     rfAlarm: "OFF",
      //     extAlarm: "OFF",
      //     receivedAt: DateTime.now().toIso8601String(),
      //   ),
      //
      //   DeviceStatus(
      //     userId: 6,
      //     phoneNo: "92123461904",
      //     mainsPower: "YES",
      //     solarPower: "OK",
      //     battery: "GOOD",
      //     signal: "GOOD",
      //     systemStatus: "DISARMED",
      //     wiredAlarm: "OFF",
      //     rfAlarm: "OFF",
      //     extAlarm: "OFF",
      //     receivedAt: DateTime.now().toIso8601String(),
      //   ),
      // ];
      list = data;
      emit(DeviceStatusLoaded(data));

      print("DeviceStatusLoaded emitted");
    } catch (e, stack) {
      print("DeviceStatus ERROR: $e");
      print(stack);

      emit(DeviceStatusError(e.toString()));
    }
  }

  Future<void> saveStatus(DeviceStatus status) async {
    await repo.insert(status);
    loadAll(); // refresh UI
  }

  Future<void> clearAll() async {
    await repo.clear();
    emit(DeviceStatusLoaded([]));
  }
}
//
// context.read<DeviceStatusCubit>().saveStatus(
// DeviceStatus(
// userId: 1,
// phoneNo: '9876543210',
// mainsPower: 'ON',
// solarPower: 'OFF',
// battery: '80%',
// signal: 'GOOD',
// systemStatus: 'ARMED',
// wiredAlarm: 'NO',
// rfAlarm: 'NO',
// extAlarm: 'NO',
// receivedAt: DateTime.now().toIso8601String(),
// ),
// );
