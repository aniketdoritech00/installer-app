import 'package:another_telephony/telephony.dart';

import '../cubits/device_status/device_status_cubit.dart';
import '../db/db_model/device_status_model.dart';
import '../repository/device_status_log.dart';

class StatusSaveHelper {
  final DeviceStatusRepository repo = DeviceStatusRepository();

  Future<void> healthStatus(
    String body,
    String phone, {
    DeviceStatusCubit? cubit,
  }) async {
    try {
      final deviceStatus = parseSmsResponse(1, phone, body);

      print("Parsed DeviceStatus: ${deviceStatus.toMap()}");

      await repo.insert(deviceStatus);

      print(" Inserted into DB successfully");

      if (cubit != null) {
        print("Refreshing UI via cubit.loadAll(updatedPhone: $phone)");
        await cubit.loadAll(updatedPhone: phone);
      } else {
        print(" Cubit is null (probably background SMS)");
      }
    } catch (e, stack) {
      print(" Error in healthStatus(): $e");
      print(stack);
    }
  }
}

// class StatusSaveHelper {
//   final DeviceStatusRepository repo = DeviceStatusRepository();
//
//   Future<void> healthStatus(
//     String body,
//     String phone, {
//     DeviceStatusCubit? cubit,
//   }) async {
//     print("Save sms helth called inside health statsuss sms");
//     final deviceStatus = parseSmsResponse(
//       1,
//       phone,
//       body ?? '', // adjust field name
//     );
//
//     await repo.insert(deviceStatus);
//     if (cubit != null) {
//       await cubit.loadAll();
//     }
//   }
// }
