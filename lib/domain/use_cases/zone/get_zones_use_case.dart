import '../../entities/zone_entity.dart';
import '../../repositories/zone_repository.dart';

class GetZonesUseCase {
  final IZoneRepository repository;

  GetZonesUseCase(this.repository);

  Future<List<ZoneEntity>> call(int siteId) async {
    return await repository.getZonesBySiteId(siteId);
  }
}
