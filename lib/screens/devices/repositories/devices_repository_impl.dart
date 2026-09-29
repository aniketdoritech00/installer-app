import 'package:di_cqur/domain/entities/site_entity.dart';
import 'package:di_cqur/domain/repositories/site_repository.dart';
import 'package:di_cqur/data/data_sources/local/site_local_datasource.dart';
import 'package:di_cqur/data/models/create_site_model.dart';

class SiteRepositoryImpl implements ISiteRepository {
  final SiteLocalDataSource localDataSource;

  SiteRepositoryImpl(this.localDataSource);
  SiteEntity _toEntity(SiteMasterModel model) {
    return SiteEntity(
      id: model.id,
      siteName: model.siteName,
      address: model.address,
      panelType: model.panelType,
      panelModel: model.panelModel,
      panelUserID: model.panelUserID,
      simNumber: model.simNumber,
      smsProtocolType: model.smsProtocolType,
      panelPin: model.panelPin,
      timeZone: model.timeZone,
      businessHours: model.businessHours,
      contactPersonDetails: model.contactPersonDetails,
      numberOfZone: model.numberOfZone,
      createdAt: model.createdAt,
      latitude: model.latitude,
      longitude: model.longitude,
      isEnable: model.isEnable ?? 1,
    );
  }

  SiteMasterModel _toModel(SiteEntity entity) {
    return SiteMasterModel(
      id: entity.id,
      siteName: entity.siteName,
      address: entity.address,
      panelType: entity.panelType,
      panelModel: entity.panelModel,
      panelUserID: entity.panelUserID,
      simNumber: entity.simNumber,
      smsProtocolType: entity.smsProtocolType,
      panelPin: entity.panelPin,
      timeZone: entity.timeZone,
      businessHours: entity.businessHours,
      contactPersonDetails: entity.contactPersonDetails,
      numberOfZone: entity.numberOfZone,
      createdAt: entity.createdAt,
      latitude: entity.latitude,
      longitude: entity.longitude,
      isEnable: entity.isEnable,
    );
  }

  @override
  Future<List<SiteEntity>> getAllSites() async {
    final models = await localDataSource.getAllSites();
    return models.map(_toEntity).toList();
  }

  @override
  Future<SiteEntity?> getSiteById(int id) async {
    final model = await localDataSource.getSiteById(id);
    return model != null ? _toEntity(model) : null;
  }

  @override
  Future<SiteEntity?> getSiteBySim(String simNumber) async {
    final model = await localDataSource.getSiteBySim(simNumber);
    return model != null ? _toEntity(model) : null;
  }

  @override
  Future<int> addSite(SiteEntity site) async {
    return await localDataSource.insertSite(_toModel(site));
  }

  @override
  Future<int> updateSite(SiteEntity site) async {
    return await localDataSource.updateSite(_toModel(site));
  }

  @override
  Future<int> deleteSite(int id) async {
    return await localDataSource.deleteSite(id);
  }

  @override
  Future<int> updateDeviceStatus(String simNumber, int isEnable) async {
    return await localDataSource.updateDeviceStatus(simNumber, isEnable);
  }

  @override
  Future<int> updatePanelPin(String simNumber, String pin) async {
    return await localDataSource.updatePanelPin(simNumber, pin);
  }

  @override
  Future<int> updateProtectionMode(String simNumber, String mode) async {
    return await localDataSource.updateProtectionMode(simNumber, mode);
  }
}
