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

      /// Generate Default Zones
      final generatedZones = List.generate(
        zoneCount,
        (index) => ZoneMasterModel(
          siteId: siteId,
          zoneIndex: index + 1,
          zoneName: "Zone ${index + 1}",
          zoneLabel: null,
          isActive: true,
        ),
      );

      /// Fetch Zones from DB
      final zonesFromDb = await ZoneService().getAllZonesBySiteId(siteId);
      debugPrint("Zones from DB: ${zonesFromDb.length}");

      /// Convert DB list to Map for fast lookup
      final Map<int, ZoneMasterModel> zoneMapFromDb = {
        for (var z in zonesFromDb)
          if (z.zoneIndex != null) z.zoneIndex!: z,
      };

      /// Merge Generated + DB Data (include any additional zones found in DB)
      final allIndices = <int>{
        ...generatedZones.map((z) => z.zoneIndex ?? 0),
        ...zoneMapFromDb.keys,
      }.where((i) => i > 0).toList()..sort();

      final finalZones = allIndices.map((index) {
        final dbZone = zoneMapFromDb[index];
        final genZone = index <= generatedZones.length ? generatedZones[index - 1] : null;

        return ZoneMasterModel(
          id: dbZone?.id,
          siteId: siteId,
          zoneIndex: index,
          zoneName: (dbZone?.zoneLabel?.isNotEmpty ?? false)
              ? dbZone!.zoneLabel
              : (dbZone?.zoneName ?? genZone?.zoneName ?? "Zone $index"),
          zoneLabel: dbZone?.zoneLabel,
          zoneRfLabel: dbZone?.zoneRfLabel,
          zoneMessage: dbZone?.zoneMessage,
          isActive: dbZone?.isActive ?? true,
          isRfActive: dbZone?.isRfActive ?? true,
        );
      }).toList();

      debugPrint("Final Zones Ready: ${finalZones.length}");
      return finalZones;
    } catch (e, stack) {
      debugPrint("ZoneLoaderService ERROR: $e");
      debugPrint("StackTrace: $stack");
      return [];
    }
  }
}
