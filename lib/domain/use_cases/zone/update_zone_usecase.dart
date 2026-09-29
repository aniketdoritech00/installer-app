import '../../repositories/zone_repository.dart';

class UpdateZoneUseCase {
  final IZoneRepository repository;

  UpdateZoneUseCase(this.repository);

  Future<int> updateLabel(int siteId, int zoneIndex, String label) async {
    return await repository.updateZoneLabel(siteId, zoneIndex, label);
  }

  Future<int> updateProperty(int siteId, int zoneIndex, bool isActive, bool isRfActive) async {
    return await repository.updateZoneProperty(siteId, zoneIndex, isActive, isRfActive);
  }
}
