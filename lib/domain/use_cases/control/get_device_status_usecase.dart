import '../../entities/device_status_entity.dart';
import '../../repositories/control_repository.dart';

class GetDeviceStatusUseCase {
  final IControlRepository repository;

  GetDeviceStatusUseCase(this.repository);

  Future<DeviceStatusEntity?> call(String phoneNo) async {
    return await repository.getDeviceStatus(phoneNo);
  }
}
