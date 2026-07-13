import 'package:di_cqur/constaints/text_containts.dart';
import 'package:di_cqur/views/settings/site_settings_details.dart';
import 'package:di_cqur/views/settings/zone_setting.dart';
import 'package:di_cqur/widget/floating_action_button.dart';
import 'package:di_cqur/widget/headings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';
import '../../cubits/site/site_cubit.dart';
import 'add_device_form.dart';

class DeviceSettings extends StatefulWidget {
  const DeviceSettings({super.key});

  @override
  State<DeviceSettings> createState() => _DeviceSettingsState();
}

class _DeviceSettingsState extends State<DeviceSettings> {
  @override
  void initState() {
    super.initState();
    context.read<SiteCubit>().loadSites(); // Added
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel Settings')),
      body: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, state) {
          print("Current State: $state");

          if (state is SiteLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is SiteError) {
            return Center(child: Text('Error: ${state.message}'));
          } else if (state is SiteLoaded) {
           // final sites = state.sites;
            final enabledSites = state.sites.where((site) => site.isEnable == 1).toList();
            if (enabledSites.isEmpty) {
              return Center(
                child: AppFab(
                  label: TextConstaints.add_device_form_title,
                  onPressed: () {
                    Navigator.push(
                      context,
                      PageTransition(
                        type: PageTransitionType.topToBottom,
                        child: const AddDeviceForm(),
                      ),
                    );
                  },
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: enabledSites.length,
              itemBuilder: (context, index) {
                final site = enabledSites[index];
                debugPrint("Sim number ${site.simNumber}");
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    onTap: () {
                      Navigator.push(
                        context,
                        PageTransition(
                          type: PageTransitionType.rightToLeft,
                          child: SiteSettingsDetails(site: site),
                        ),
                      );
                    },
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.cloud_circle_outlined,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                    title: headingWidget(heading: site.siteName),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        normalTextWidget(
                          heading:
                              "Panel: ${site.panelType} UserId: (${site.panelUserID})",
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.arrow_forward_ios_outlined,
                          color: Colors.blue,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          } else if (state is SiteByPhoneLoaded) {
            // Prevent blank screen if this state comes
            return const Center(child: CircularProgressIndicator());
          }

          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}

// import 'package:di_cqur/constaints/text_containts.dart';
// import 'package:di_cqur/views/settings/site_settings_details.dart';
// import 'package:di_cqur/views/settings/zone_setting.dart';
// import 'package:di_cqur/widget/floating_action_button.dart';
// import 'package:di_cqur/widget/headings.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:page_transition/page_transition.dart';
// import '../../cubits/site/site_cubit.dart';
// import 'add_device_form.dart';
//
// class DeviceSettings extends StatefulWidget {
//   const DeviceSettings({super.key});
//
//   @override
//   State<DeviceSettings> createState() => _DeviceSettingsState();
// }
//
// class _DeviceSettingsState extends State<DeviceSettings> {
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Panel Settings'),
//       ),
//       body: BlocBuilder<SiteCubit, SiteState>(
//         builder: (context, state) {
//           if (state is SiteLoading) {
//             return const Center(child: CircularProgressIndicator());
//           } else if (state is SiteError) {
//             return Center(child: Text('Error: ${state.message}'));
//           } else if (state is SiteLoaded) {
//             final sites = state.sites;
//
//             if (sites.isEmpty) {
//               // Show empty state with FAB in the center
//               return Center(
//                 child: AppFab(
//                   label: TextConstaints.add_device_form_title,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       PageTransition(
//                         type: PageTransitionType.topToBottom,
//                         child: const AddDeviceForm(),
//                       ),
//                     );
//                   },
//                 ),
//               );
//             }
//
//             return ListView.builder(
//               padding: const EdgeInsets.all(10),
//               itemCount: sites.length,
//               itemBuilder: (context, index) {
//                 final site = sites[index];
//                 print("Sim number ${site.simNumber}");
//                 return Card(
//                   elevation: 2,
//                   margin: const EdgeInsets.symmetric(vertical: 8),
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(12)),
//                   child: ListTile(
//                     onTap: () {
//                       Navigator.push(
//                         context,
//                         PageTransition(
//                           type: PageTransitionType.rightToLeft,
//                           child: SiteSettingsDetails(site: site,),
//                         ),
//                       );
//                     },
//                     leading: Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: BoxDecoration(
//                         color: Colors.blue.withOpacity(0.1),
//                         shape: BoxShape.circle,
//                       ),
//                       child: const Icon(
//                         Icons.cloud_circle_outlined,
//                         color: Colors.blue,
//                         size: 40,
//                       ),
//                     ),
//                     title: headingWidget(heading: site.siteName),
//                     subtitle: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         normalTextWidget(
//                             heading:
//                     "Panel: ${site.panelType} UserId: (${site.panelUserID})"),
//                       ],
//                     ),
//                     isThreeLine: false,
//                     trailing: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(Icons.arrow_forward_ios_outlined, color: Colors.blue),
//                         // IconButton(
//                         //   icon: const Icon(Icons.edit, color: Colors.blue),
//                         //   onPressed: () {
//                         //     Navigator.push(
//                         //       context,
//                         //       PageTransition(
//                         //         type: PageTransitionType.rightToLeft,
//                         //         child: ZoneSettings(
//                         //
//                         //           phoneNo: site.simNumber,
//                         //         ),
//                         //       ),
//                         //     );
//                         //   },
//                         // ),
//                         // IconButton(
//                         //   icon: const Icon(Icons.delete, color: Colors.red),
//                         //   onPressed: () async {
//                         //     await context
//                         //         .read<SiteCubit>()
//                         //         .deleteSite(site.id!);
//                         //   },
//                         // ),
//                       ],
//                     ),
//                   ),
//                 );
//               },
//             );
//           }
//
//           return const SizedBox();
//         },
//       ),
//
//     );
//   }
// }
//
//
