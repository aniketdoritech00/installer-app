import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';

part 'device_status_state.dart';

class DeviceStatusCubit extends Cubit<DeviceStatusState> {
  final DeviceStatusRepository repo = DeviceStatusRepository();
  List<DeviceStatus> list = [];

  DeviceStatusCubit() : super(DeviceStatusInitial());

  Future<void> loadAll({String? updatedPhone, bool silent = false}) async {
    debugPrint("DeviceStatusCubit.loadAll() called (silent: $silent)");

    if (state is! DeviceStatusLoaded && !silent) {
      emit(DeviceStatusLoading());
    }

    try {
      final data = await repo.getAll();

      debugPrint("DB returned ${data.length} records");

      for (var item in data) {
        debugPrint("Status -> ${item.systemStatus} | ${item.phoneNo}");
      }

      list = data;
      emit(DeviceStatusLoaded(data, lastUpdatedPhone: updatedPhone));

      debugPrint("DeviceStatusLoaded emitted. Updated phone: $updatedPhone");
    } catch (e, stack) {
      debugPrint("DeviceStatus ERROR: $e");
      debugPrint(stack.toString());

      if (state is! DeviceStatusLoaded) {
        emit(DeviceStatusError(e.toString()));
      }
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
