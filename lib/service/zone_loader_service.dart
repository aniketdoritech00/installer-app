import 'package:flutter/material.dart';
import 'package:di_cqur/db/db_model/settings_model/zone_master_model.dart';
import 'package:di_cqur/repository/site_repo.dart';
import 'package:di_cqur/repository/zone_label_repo.dart';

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

      final zoneCount = int.tryParse(site.numberOfZone.toString()) ?? 0;
      debugPrint("Zone Count: $zoneCount");

      /// Generate Default Zones (fallback)
      final generatedZones = List.generate(
        zoneCount,
        (index) => ZoneMasterModel(
          siteId: siteId,
          zoneIndex: index + 1,
          zoneName: "Zone ${index + 1}",
          zoneLabel: null,
          isActive: false,
        ),
      );

      ///  Fetch Zones from DB (label + status combined)
      final zonesFromDb = await ZoneService().getAllZonesBySiteId(siteId);

      debugPrint(" Zones from DB: ${zonesFromDb.length}");

      ///  Convert DB list → Map for fast lookup
      final Map<int, ZoneMasterModel> zoneMapFromDb = {
        for (var z in zonesFromDb)
          int.tryParse(
                    z.zoneIndex!.toString().replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0:
              z,
      };

      debugPrint("🗺 ZoneMap keys: ${zoneMapFromDb.keys.toList()}");

      /// Merge Generated + DB Data
      final finalZones = generatedZones.map((zone) {
        final index = zone.zoneIndex ?? 0;
        final dbZone = zoneMapFromDb[index];

        return ZoneMasterModel(
          siteId: zone.siteId,
          zoneIndex: index,

          ///  Prefer DB label if exists
          zoneName: (dbZone?.zoneLabel?.isNotEmpty ?? false)
              ? dbZone!.zoneLabel
              : zone.zoneName,

          zoneLabel: dbZone?.zoneLabel,

          ///  Prefer DB status if exists
          isActive: dbZone?.isActive ?? false,
        );
      }).toList();

      debugPrint(" Final Zones Ready: ${finalZones.length}");

      return finalZones;
    } catch (e, stack) {
      debugPrint(" ZoneLoaderService ERROR: $e");
      debugPrint("StackTrace: $stack");
      return [];
    }
  }
}
// }import 'package:di_cqur/db/db_model/settings_model/zone_master_model.dart';
// import 'package:di_cqur/db/db_model/settings_model/zone_status_check.dart';
// import 'package:di_cqur/repository/site_repo.dart';
// import 'package:di_cqur/repository/zone_label_repo.dart';
// import 'package:di_cqur/repository/zone_status_repo.dart';
// import 'package:flutter/material.dart';
//
// class ZoneLoaderService {
//   static Future<List<ZoneSetting>> loadZones(int siteId) async {
//     debugPrint("loadZones() called for: $siteId");
//
//     final site = await SiteRepository().getById(siteId);
//
//     if (site == null) {
//       debugPrint(" Site not found for phone: $siteId");
//       return [];
//     }
//
//     debugPrint("Site found: ${site.siteName}");
//     debugPrint("Raw numberOfZone: ${site.numberOfZone}");
//
//     final zoneCount = int.tryParse(site.numberOfZone.toString()) ?? 0;
//     debugPrint("Parsed zoneCount: $zoneCount");
//
//     /// Generate default zones
//     List<ZoneMasterModel> generatedZones = List.generate(
//       zoneCount,
//           (index) => ZoneMasterModel(
//         panelId: siteId,
//         zoneIndex: index + 1,
//         zoneName: 'Zone ${index + 1}',
//         isActive: false,
//       ),
//     );
//
//     /// Fetch labels
//     final labels =
//     await ZoneService().getAllZonesBySiteId(phoneNo);
//
//     final Map<int, String> labelMap = {
//       for (var l in labels)
//         int.tryParse(
//           l.zoneName.replaceAll(RegExp(r'[^0-9]'), ''),
//         ) ??
//             0: l.zoneLabel
//     };
//
//     debugPrint("🏷 Label Map: $labelMap");
//
//     /// Fetch saved status
//     final savedStatuses =
//     await ZoneStatusRepository().getZones(phoneNo);
//
//     final Map<int, bool> statusMap = {
//       for (var s in savedStatuses) s.index: s.enabled
//     };
//
//     debugPrint(" Status Map: $statusMap");
//
//     ///  Merge data
//     for (var zone in generatedZones) {
//       if (labelMap.containsKey(zone.index) &&
//           labelMap[zone.index]!.isNotEmpty) {
//         zone.name = labelMap[zone.index]!;
//       }
//
//       if (statusMap.containsKey(zone.index)) {
//         zone.enabled = statusMap[zone.index]!;
//       }
//     }
//
//     debugPrint(" Final Zones Loaded: ${generatedZones.length}");
//
//     return generatedZones;
//   }
// }
