import 'package:flutter/material.dart';

import '../db/db_model/settings_model/zone_status_check.dart';

Future<List<ZoneSetting>?> showZoneSettingBottomSheet({
  required BuildContext context,
  required List<ZoneSetting> zones,
}) {
  final localZones = zones
      .map((z) => ZoneSetting(
    simNumber: z.simNumber,
    index: z.index,
    name: z.name,
    enabled: z.enabled,
  ))
      .toList();

  return showModalBottomSheet<List<ZoneSetting>>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      final theme = Theme.of(context);
      final colors = theme.colorScheme;

      return StatefulBuilder(
        builder: (context, setState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: colors.outline,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),

                Text(
                  'Zone Settings',
                  style: theme.textTheme.titleLarge,
                ),

                const SizedBox(height: 16),

                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: localZones.length,
                    separatorBuilder: (_, __) =>
                    const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final zone = localZones[i];

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                          colors.primary.withOpacity(0.1),
                          child: Text(
                            zone.index.toString(),
                            style: TextStyle(
                                color: colors.primary),
                          ),
                        ),
                        title: Text(zone.name),
                        trailing: Switch(
                          value: zone.enabled,
                          activeColor: colors.primary,
                          onChanged: (value) {
                            setState(() {
                              zone.enabled = value;
                            });
                          },
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        text: 'Cancel',
                        style: AppButtonStyle.outlined,
                        height: 50,
                        borderRadius: 14,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        text: 'Save',
                        height: 50,
                        borderRadius: 14,
                        onPressed: () => Navigator.pop(context, localZones),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    },
  );
}



// import 'package:flutter/material.dart';
//
// class ZoneSetting {
//   final int index;
//   final String name;
//   bool enabled;
//
//   ZoneSetting({
//     required this.index,
//     required this.name,
//     required this.enabled,
//   });
// }
//
// Future<List<ZoneSetting>?> showZoneSettingBottomSheet({
//   required BuildContext context,
//   required List<ZoneSetting> zones,
// }) {
//   // Create a mutable copy so original list is untouched
//   final List<ZoneSetting> localZones =
//   zones.map((z) => ZoneSetting(index: z.index, name: z.name, enabled: z.enabled)).toList();
//
//   return showModalBottomSheet<List<ZoneSetting>>(
//     context: context,
//     isScrollControlled: true,
//     shape: const RoundedRectangleBorder(
//       borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//     ),
//     builder: (context) {
//       final theme = Theme.of(context);
//       final colors = theme.colorScheme;
//
//       return StatefulBuilder(
//         builder: (context, setState) {
//           return Padding(
//             padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 // Header
//                 Container(
//                   width: 40,
//                   height: 4,
//                   margin: const EdgeInsets.only(bottom: 12),
//                   decoration: BoxDecoration(
//                     color: colors.outline,
//                     borderRadius: BorderRadius.circular(4),
//                   ),
//                 ),
//
//                 Text(
//                   'Zone Settings',
//                   style: theme.textTheme.titleLarge,
//                 ),
//
//                 const SizedBox(height: 16),
//
//                 // Zone list
//                 Flexible(
//                   child: ListView.separated(
//                     shrinkWrap: true,
//                     itemCount: localZones.length,
//                     separatorBuilder: (_, __) => const Divider(height: 1),
//                     itemBuilder: (context, i) {
//                       final zone = localZones[i];
//
//                       return ListTile(
//                         leading: CircleAvatar(
//                           backgroundColor: colors.primary.withOpacity(0.1),
//                           child: Text(
//                             zone.index.toString(),
//                             style: TextStyle(color: colors.primary),
//                           ),
//                         ),
//                         title: Text(zone.name),
//                         trailing: Switch(
//                           value: zone.enabled,
//                           activeColor: colors.primary,
//                           onChanged: (value) {
//                             setState(() {
//                               zone.enabled = value;
//                             });
//                           },
//                         ),
//                       );
//                     },
//                   ),
//                 ),
//
//                 const SizedBox(height: 16),
//
//                 // Actions
//                 Row(
//                   children: [
//                     Expanded(
//                       child: OutlinedButton(
//                         onPressed: () => Navigator.pop(context),
//                         child: const Text('Cancel'),
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: ElevatedButton(
//                         onPressed: () => Navigator.pop(context, localZones),
//                         child: const Text('Save'),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           );
//         },
//       );
//     },
//   );
// }
