

import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';

Future<String> getFormattedEvent(String event, String phoneNumber) async {
  try {
    final regex = RegExp(r'ZONE\s*(\d+)', caseSensitive: false);

    final match = regex.firstMatch(event);

    if (match == null) {
      return event;
    }

    final zoneNumber = int.tryParse(match.group(1) ?? '');

    if (zoneNumber == null) {
      return event;
    }

    /// FIND SITE BY PHONE
    final site = await SiteRepository().getByPhone(phoneNumber);

    if (site == null) {
      return event;
    }

    /// LOAD ZONES OF THAT SITE
    if (site.id != null) {
      final zones = await ZoneService().getAllZonesBySiteId(site.id!);

      /// FIND MATCHING ZONE
      final zone = zones.cast<ZoneMasterModel?>().firstWhere(
        (z) => z?.zoneIndex == zoneNumber,
        orElse: () => null,
      );

      /// FALLBACK
      final zoneLabel = zone?.zoneLabel?.trim().isNotEmpty == true
          ? zone!.zoneLabel!
          : "Zone $zoneNumber";

      return event.replaceFirst(regex, zoneLabel);
    }
    return event;
  } catch (e) {
    return event;
  }
}

// import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
//
// String getFormattedEvent(
//     String event,
//     List<ZoneMasterModel> zones,
//     ) {
//   final regex = RegExp(r'ZONE\s*(\d+)', caseSensitive: false);
//
//   final match = regex.firstMatch(event);
//
//   if (match == null) {
//     return event;
//   }
//
//   final zoneNumber = int.tryParse(match.group(1) ?? '');
//
//   if (zoneNumber == null) {
//     return event;
//   }
//
//   /// Find matching zone
//   final zone = zones.cast<ZoneMasterModel?>().firstWhere(
//         (z) => z?.zoneIndex == zoneNumber,
//     orElse: () => null,
//   );
//
//   /// Fallback to Zone X if label not found
//   final zoneLabel =
//   zone?.zoneLabel?.trim().isNotEmpty == true
//       ? zone!.zoneLabel!
//       : "Zone $zoneNumber";
//
//   return event.replaceFirst(
//     regex,
//     zoneLabel,
//   );
// }
