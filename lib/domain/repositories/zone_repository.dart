import '../entities/zone_entity.dart';

abstract class IZoneRepository {
  Future<List<ZoneEntity>> getZonesBySiteId(int siteId);
  Future<int> insertZone(ZoneEntity zone);
  Future<int> updateZoneLabel(int siteId, int zoneIndex, String label);
  Future<int> updateZoneProperty(int siteId, int zoneIndex, bool isActive, bool isRfActive);
}
