import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';
import 'package:flutter/material.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';

class ZoneLoaderService {
  static Future<List<ZoneMasterModel>> loadZones(int siteId) async {
    try {
      debugPrint("loadZones() called for: $siteId");

      /// Get Site
      final site = await SiteRepository().getById(siteId);

      if (site == null) {
        debugPrint("Site not found for: $siteId");
        final fallbackZones = await ZoneService().getAllZonesBySiteId(siteId);
        return fallbackZones;
      }

      debugPrint("Site found: ${site.siteName}");

      var zoneCount = int.tryParse(site.numberOfZone.toString()) ?? 0;
      if (zoneCount <= 0) {
        zoneCount = 8;
      }
      debugPrint("Zone Count: $zoneCount");


      /// Fetch Zones from DB
      final zonesFromDb = await ZoneService().getAllZonesBySiteId(siteId);
      debugPrint("Zones from DB: ${zonesFromDb.length}");

      /// Convert DB list to Map for fast lookup
      final Map<int, ZoneMasterModel> zoneMapFromDb = {
        for (var z in zonesFromDb)
          if (z.zoneIndex != null) z.zoneIndex!: z,
      };

      // Clean up any excess rows in DB if DB has more than zoneCount
      if (zonesFromDb.any((z) => (z.zoneIndex ?? 0) > zoneCount)) {
        await ZoneService().deleteZonesBeyondIndex(siteId, zoneCount);
      }

      /// Strictly return exactly zoneCount zones (1..zoneCount)
      final finalZones = List.generate(zoneCount, (i) {
        final index = i + 1;
        final dbZone = zoneMapFromDb[index];

        return ZoneMasterModel(
          id: dbZone?.id,
          siteId: siteId,
          zoneIndex: index,
          zoneName: (dbZone?.zoneLabel?.isNotEmpty ?? false)
              ? dbZone!.zoneLabel
              : (dbZone?.zoneName ?? "Zone $index"),
          zoneLabel: dbZone?.zoneLabel,
          zoneRfLabel: dbZone?.zoneRfLabel,
          zoneMessage: dbZone?.zoneMessage,
          isActive: dbZone?.isActive ?? true,
          isRfActive: dbZone?.isRfActive ?? true,
        );
      });

      debugPrint("Final Zones Ready: ${finalZones.length}");
      return finalZones;
    } catch (e, stack) {
      debugPrint("ZoneLoaderService ERROR: $e");
      debugPrint("StackTrace: $stack");
      return [];
    }
  }
}
