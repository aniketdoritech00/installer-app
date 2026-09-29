import 'package:di_cqur/domain/entities/zone_entity.dart';
import 'package:di_cqur/domain/repositories/zone_repository.dart';
import 'package:di_cqur/data/data_sources/local/zone_local_datasource.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';

class ZoneRepositoryImpl implements IZoneRepository {
  final ZoneLocalDataSource localDataSource;

  ZoneRepositoryImpl(this.localDataSource);

  ZoneEntity _toEntity(ZoneMasterModel model) {
    return ZoneEntity(
      id: model.id,
      siteId: model.siteId ?? 0,
      zoneIndex: model.zoneIndex ?? 1,
      zoneName: model.zoneName ?? 'Zone ${model.zoneIndex ?? 1}',
      zoneLabel: model.zoneLabel ?? '',
      zoneRfLabel: model.zoneRfLabel ?? '',
      zoneMessage: model.zoneMessage ?? '',
      isActive: model.isActive ?? true,
      isRfActive: model.isRfActive ?? true,
    );
  }

  ZoneMasterModel _toModel(ZoneEntity entity) {
    return ZoneMasterModel(
      id: entity.id,
      siteId: entity.siteId,
      zoneIndex: entity.zoneIndex,
      zoneName: entity.zoneName,
      zoneLabel: entity.zoneLabel,
      zoneRfLabel: entity.zoneRfLabel,
      zoneMessage: entity.zoneMessage,
      isActive: entity.isActive,
      isRfActive: entity.isRfActive,
    );
  }

  @override
  Future<List<ZoneEntity>> getZonesBySiteId(int siteId) async {
    final models = await localDataSource.getZonesBySiteId(siteId);
    return models.map(_toEntity).toList();
  }

  @override
  Future<int> insertZone(ZoneEntity zone) async {
    return await localDataSource.insertZone(_toModel(zone));
  }

  @override
  Future<int> updateZoneLabel(int siteId, int zoneIndex, String label) async {
    return await localDataSource.updateZoneLabel(siteId, zoneIndex, label);
  }

  @override
  Future<int> updateZoneProperty(
    int siteId,
    int zoneIndex,
    bool isActive,
    bool isRfActive,
  ) async {
    return await localDataSource.updateZoneProperty(siteId, zoneIndex, isActive, isRfActive);
  }
}
