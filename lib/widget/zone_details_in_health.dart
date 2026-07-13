import 'package:flutter/material.dart';

// Model for zone
class Zone {
  final String zoneName;
  final String zoneStatus;

  Zone({required this.zoneName, required this.zoneStatus});
}

// Dummy data list
List<Zone> dummyZones = [
  Zone(zoneName: "Zone A", zoneStatus: "Active"),
  Zone(zoneName: "Zone B", zoneStatus: "Inactive"),
  Zone(zoneName: "Zone C", zoneStatus: "Active"),
  Zone(zoneName: "Zone D", zoneStatus: "Pending"),
  Zone(zoneName: "Zone E", zoneStatus: "Inactive"),
];

Widget ZoneListView(BuildContext context) {
  return ListView.builder(
    scrollDirection: Axis.vertical,
    itemCount: dummyZones.length,
    itemBuilder: (context, index) {
      final zone = dummyZones[index];
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [

            Row(
              children: [
                Icon(
                  zone.zoneStatus == "Active" ? Icons.check_circle : Icons.cancel,
                  color: zone.zoneStatus == "Active" ? Colors.green : Colors.red,
                ),
                SizedBox(width: 8),
                Text(
                  zone.zoneName,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            Text(
              zone.zoneStatus,
              style: TextStyle(
                color: zone.zoneStatus == "Active" ? Colors.green : Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    },
  );

}

