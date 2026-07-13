import 'package:di_cqur/views/settings/widgte/appbar_with_subtitle.dart';
import 'package:di_cqur/views/settings/zone_setting.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';

import '../../cubits/zone_lable/zone_lable_cubit.dart';
import '../../db/db_model/settings_model/zoneMasterModel.dart';
import '../../utils/short_popup.dart';

class ZonesList extends StatefulWidget {
  final String siteName;
  final String phoneNo;
  final int siteId; //  REQUIRED

  const ZonesList({
    super.key,
    required this.siteName,
    required this.phoneNo,
    required this.siteId,
  });

  @override
  State<ZonesList> createState() => _ZonesListState();
}

class _ZonesListState extends State<ZonesList> {
  @override
  void initState() {
    super.initState();

    ///  Load via Cubit
    context.read<ZoneCubit>().loadZones(widget.siteId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Zones',
          subtitle: widget.siteName,
        ),
        //title:  Text('Zones ${widget.siteName}' , softWrap: true,)
      ),

      body: BlocBuilder<ZoneCubit, ZoneState>(
        builder: (context, state) {
          /// LOADING
          if (state is ZoneLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          ///  ERROR
          if (state is ZoneError) {
            return Center(child: Text(state.message));
          }

          /// LOADED
          // if (state is ZoneLoaded) {
          //   final zones = state.zoneMap.values.toList()
          //     ..sort((a, b) =>
          //         (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));
          //
          //   if (zones.isEmpty) {
          //     return const Center(child: Text("No zones found"));
          //   }
          /// LOADED
          if (state is ZoneLoaded) {
            final zones = List<ZoneMasterModel>.from(state.zones)
              ..sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));

            if (zones.isEmpty) {
              return const Center(child: Text("No zones found"));
            }
            return ListView.builder(
              itemCount: zones.length,
              itemBuilder: (context, index) {
                final zone = zones[index];

                final isEnabled = zone.isActive ?? false;

                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          isEnabled ? Icons.shield : Icons.shield_outlined,
                          color: isEnabled ? Colors.blueAccent : Colors.grey,
                        ),

                        title: Text(
                          zone.zoneLabel != null
                              ? zone.zoneLabel.toString()
                              : (zone.zoneName ?? "Zone"),
                        ),

                        onTap: isEnabled
                            ? () {
                                Navigator.push(
                                  context,
                                  PageTransition(
                                    type: PageTransitionType.rightToLeft,
                                    child: ZoneSettings(
                                      siteName: widget.siteName,
                                      phoneNo: widget.phoneNo,
                                      zoneNumber: zone.zoneIndex ?? index,
                                    ),
                                  ),
                                );
                              }
                            : () {
                                showCallerIdMiniPopup(
                                  context,
                                  'Zone Disabled',
                                  actionMassage: 'Please enable zone',
                                );
                              },
                      ),

                      const Divider(thickness: 1, height: 1),
                    ],
                  ),
                );
              },
            );
          }

          return const SizedBox();
        },
      ),
    );
  }
}

//
// import 'package:di_cqur/db/db_model/settings_model/zone_status_check.dart';
// import 'package:di_cqur/views/settings/zone_setting.dart';
// import 'package:flutter/material.dart';
// import 'package:page_transition/page_transition.dart';
// import '../../service/zone_loader_service.dart';
// import '../../utils/short_popup.dart';
//
// class ZonesList extends StatefulWidget {
//   final String phoneNo;
//
//   const ZonesList({super.key, required this.phoneNo});
//
//   @override
//   State<ZonesList> createState() => _ZonesListState();
// }
//
// class _ZonesListState extends State<ZonesList> {
//   List<ZoneSetting> zones = [];
//
//   @override
//   void initState() {
//     super.initState();
//     loadZones();
//   }
//
//   Future<void> loadZones() async {
//     final result = await ZoneLoaderService.loadZones(widget.phoneNo);
//
//     setState(() {
//       zones = result;
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     if (zones.isEmpty) {
//       return const Center(child: CircularProgressIndicator());
//     }
//
//     return Scaffold(
//       appBar: AppBar(
//         title: Text('Zones'),
//       ),
//       body: ListView.builder(
//         itemCount: zones.length,
//         itemBuilder: (context, index) {
//           final zone = zones[index];
//
//           return Padding(
//             padding: const EdgeInsets.all(8.0),
//             child: Column(
//               children: [
//                 ListTile(
//                   leading: Icon(
//                     zone.enabled ? Icons.shield : Icons.shield_outlined,
//                     color: zone.enabled ? Colors.blueAccent : Colors.grey,
//                   ),
//                   title: Text(zone.name),
//                   onTap: zone.enabled?() {
//                     Navigator.push(
//                       context,
//                       PageTransition(
//                         type: PageTransitionType.rightToLeft,
//                         child: ZoneSettings(phoneNo: widget.phoneNo,zoneNumber:index),
//                       ),
//                     );
//                   }:(){
//                     showCallerIdMiniPopup(context ,'Zone Disabled' ,actionMassage: 'Please enable zone');
//                   }
//                 ),
//
//                 const Divider(
//                   thickness: 1,
//                   height: 1,
//                 ),
//               ],
//             ),
//
//           );
//         },
//       ),
//     );
//   }
// }
