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
  Future<void> loadAll({String? updatedPhone}) async {
    print("DeviceStatusCubit.loadAll() called");

    emit(DeviceStatusLoading());

    try {
      final data = await repo.getAll();

      print("DB returned ${data.length} records");

      for (var item in data) {
        print("Status -> ${item.systemStatus} | ${item.phoneNo}");
      }
      
      list = data;
      emit(DeviceStatusLoaded(data, lastUpdatedPhone: updatedPhone));

      print("DeviceStatusLoaded emitted. Updated phone: $updatedPhone");
    } catch (e, stack) {
      print("DeviceStatus ERROR: $e");
      print(stack);

      emit(DeviceStatusError(e.toString()));
    }
  }

  Future<void> saveStatus(DeviceStatus status) async {
    await repo.insert(status);
    loadAll(updatedPhone: status.phoneNo); // Pass the updated phone number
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
