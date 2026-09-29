import '../entities/site_entity.dart';

abstract class ISiteRepository {
  Future<List<SiteEntity>> getAllSites();
  Future<SiteEntity?> getSiteById(int id);
  Future<SiteEntity?> getSiteBySim(String simNumber);
  Future<int> addSite(SiteEntity site);
  Future<int> updateSite(SiteEntity site);
  Future<int> deleteSite(int id);
  Future<int> updateDeviceStatus(String simNumber, int isEnable);
  Future<int> updatePanelPin(String simNumber, String pin);
  Future<int> updateProtectionMode(String simNumber, String mode);
}
