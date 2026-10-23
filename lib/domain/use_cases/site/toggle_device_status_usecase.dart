import '../../repositories/site_repository.dart';

class ToggleDeviceStatusUseCase {
  final ISiteRepository repository;

  ToggleDeviceStatusUseCase(this.repository);

  Future<int> call(String simNumber, int isEnable) async {
    return await repository.updateDeviceStatus(simNumber, isEnable);
  }
}
