import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';

class ZoneLoaderService {
  static Future<List<ZoneMasterModel>> loadZones(int siteId) async {
    try {
      debugPrint("loadZones() called for: $siteId");

      /// Get Site
      final site = await SiteRepository().getById(siteId);

      if (site == null) {
        debugPrint("Site not found for: $siteId");
        return [];
      }

      debugPrint("Site found: ${site.siteName}");

      /// Fetch Zones from DB
      final zonesFromDb = await ZoneService().getAllZonesBySiteId(siteId)
        ..sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));
      debugPrint("Zones from DB: ${zonesFromDb.length}");

      final lastSyncTime =
          await AppPreferences.get('lastZoneSyncTime_$siteId', '') as String;
      final hasSyncedZones = lastSyncTime.isNotEmpty;

      if (hasSyncedZones) {
        return zonesFromDb;
      }

      final selectedZoneCount = int.tryParse(site.numberOfZone) ?? 0;
      if (selectedZoneCount <= 0) {
        return zonesFromDb;
      }

      final persistedByIndex = {
        for (final zone in zonesFromDb)
          if (zone.zoneIndex != null) zone.zoneIndex!: zone,
      };
      final zones = List.generate(selectedZoneCount, (i) {
        final index = i + 1;
        return persistedByIndex.remove(index) ??
            ZoneMasterModel(
              siteId: siteId,
              zoneIndex: index,
              zoneName: 'Zone $index',
              isActive: true,
              isRfActive: true,
            );
      });
      zones.addAll(persistedByIndex.values);
      zones.sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));
      return zones;
    } catch (e, stack) {
      debugPrint("ZoneLoaderService ERROR: $e");
      debugPrint("StackTrace: $stack");
      return [];
    }
  }
}
