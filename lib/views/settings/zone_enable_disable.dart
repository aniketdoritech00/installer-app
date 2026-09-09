import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/db/db_model/settings_model/zone_master_model.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/settings/widget/appbar_with_subtitle.dart';

class ZoneEnableDisableScreen extends StatefulWidget {
  final String siteName;
  final String phoneNo;
  final int siteId;

  const ZoneEnableDisableScreen({
    super.key,
    required this.phoneNo,
    required this.siteId,
    required this.siteName,
  });

  @override
  State<ZoneEnableDisableScreen> createState() =>
      _ZoneEnableDisableScreenState();
}

class _ZoneEnableDisableScreenState extends State<ZoneEnableDisableScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<ZoneCubit>().loadZones(widget.siteId);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [ZoneEnableDisableScreen] Resumed - Refreshing status");
      AppPreferences.reload();
      context.read<ZoneCubit>().loadZones(widget.siteId);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Zone Enable / Disable',
          subtitle: widget.siteName,
        ),
        // title: Text("Zone Enable / Disable${widget.siteName}" , softWrap: true,),
        actions: [
          IconButton(
            icon: const Icon(Icons.select_all),
            tooltip: "Enable All",
            onPressed: () {
              context.read<ZoneCubit>().enableAll();
            },
          ),
          IconButton(
            icon: const Icon(Icons.block),
            tooltip: "Disable All",
            onPressed: () {
              context.read<ZoneCubit>().disableAll();
            },
          ),
        ],
      ),

      body: BlocBuilder<ZoneCubit, ZoneState>(
        builder: (context, state) {
          /// LOADING
          if (state is ZoneLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          /// ERROR
          if (state is ZoneError) {
            return Center(child: Text(state.message));
          }

          /// LOADED
          if (state is ZoneLoaded) {
            if (state.siteId != widget.siteId) {
              context.read<ZoneCubit>().loadZones(widget.siteId);
              return const Center(child: CircularProgressIndicator());
            }

            final zones = List<ZoneMasterModel>.from(state.zones);
            // ..sort((a, b) =>
            //     (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));

            if (zones.isEmpty) {
              return const Center(child: Text("No zones found"));
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<ZoneCubit>().loadZones(widget.siteId);
              },
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: zones.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final zone = zones[i];
                  debugPrint("printing zones ${zone.zoneName}");
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: colors.primary.withOpacity(0.1),
                      child: Text(
                        "${zone.zoneIndex ?? 0}", // FIXED
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    title: Text(
                      zone.zoneLabel != null
                          ? zone.zoneLabel.toString()
                          : (zone.zoneName ?? "Zone"), // FIXED
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),

                    subtitle: Text(
                      (zone.isActive ?? false) ? "Enabled" : "Disabled",
                      style: TextStyle(
                        color: (zone.isActive ?? false)
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),

                    trailing: Switch(
                      value: zone.isActive ?? false,
                      activeColor: colors.primary,
                      onChanged: (value) {
                        ///  Cubit handles everything
                        context.read<ZoneCubit>().toggleZone(zone.id!, value);
                      },
                    ),
                  );
                },
              ),
            );
          }

          return const SizedBox();
        },
      ),
    );
  }
}

// import 'package:flutter/material.dart';
//
// import '../../db/db_model/settings_model/zone_status_check.dart';
// import '../../repository/zone_status_repo.dart';
// import '../../service/zone_loader_service.dart';
//
// // 👉 Replace with your actual imports
// // import 'zone_loader_service.dart';
// // import 'zone_status_repository.dart';
// // import 'zone_setting_model.dart';
//
// class ZoneEnableDisableScreen extends StatefulWidget {
//   final String phoneNo;
//
//   const ZoneEnableDisableScreen({
//     super.key,
//     required this.phoneNo,
//   });
//
//   @override
//   State<ZoneEnableDisableScreen> createState() =>
//       _ZoneEnableDisableScreenState();
// }
//
// class _ZoneEnableDisableScreenState
//     extends State<ZoneEnableDisableScreen> {
//   List<ZoneSetting> zones = [];
//   bool isLoading = true;
//   bool isSaving = false;
//
//   @override
//   void initState() {
//     super.initState();
//     loadZones();
//   }
//
//   // 🔄 Load zones from API/service
//   Future<void> loadZones() async {
//     setState(() => isLoading = true);
//
//     try {
//       final result =
//       await ZoneLoaderService.loadZones(widget.phoneNo);
//
//       setState(() {
//         zones = result;
//       });
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Failed to load zones: $e")),
//       );
//     } finally {
//       setState(() => isLoading = false);
//     }
//   }
//
//   //  Save zones to DB/API
//   Future<void> saveZones() async {
//     setState(() => isSaving = true);
//
//     try {
//       for (var zone in zones) {
//         await ZoneStatusRepository().insertZone(zone);
//       }
//
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Zones updated successfully")),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Save failed: $e")),
//       );
//     } finally {
//       setState(() => isSaving = false);
//     }
//   }
//
//   // 🔘 Enable all zones
//   void enableAll() {
//     setState(() {
//       for (var z in zones) {
//         z.enabled = true;
//       }
//     });
//     saveZones();
//   }
//
//   // 🔘 Disable all zones
//   void disableAll() {
//     setState(() {
//       for (var z in zones) {
//         z.enabled = false;
//       }
//     });
//     saveZones();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final colors = Theme.of(context).colorScheme;
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Zone Enable / Disable"),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.select_all),
//             tooltip: "Enable All",
//             onPressed: enableAll,
//           ),
//           IconButton(
//             icon: const Icon(Icons.block),
//             tooltip: "Disable All",
//             onPressed: disableAll,
//           ),
//           // IconButton(
//           //   icon: isSaving
//           //       ? const SizedBox(
//           //     height: 20,
//           //     width: 20,
//           //     child: CircularProgressIndicator(strokeWidth: 2),
//           //   )
//           //       : const Icon(Icons.save),
//           //   onPressed: isSaving ? null : saveZones,
//           // ),
//         ],
//       ),
//
//       body: isLoading
//           ? const Center(child: CircularProgressIndicator())
//
//           : zones.isEmpty
//           ? const Center(child: Text("No zones found"))
//
//           : RefreshIndicator(
//         onRefresh: loadZones,
//         child: ListView.separated(
//           physics: const AlwaysScrollableScrollPhysics(),
//           itemCount: zones.length,
//           separatorBuilder: (_, __) =>
//           const Divider(height: 1),
//           itemBuilder: (context, i) {
//             final zone = zones[i];
//
//             return ListTile(
//               contentPadding:
//               const EdgeInsets.symmetric(
//                   horizontal: 16, vertical: 8),
//
//               leading: CircleAvatar(
//                 backgroundColor:
//                 colors.primary.withOpacity(0.1),
//                 child: Text(
//                   zone.index.toString(),
//                   style: TextStyle(
//                       color: colors.primary,
//                       fontWeight: FontWeight.bold),
//                 ),
//               ),
//
//               title: Text(
//                 zone.name,
//                 style: const TextStyle(
//                     fontWeight: FontWeight.w500),
//               ),
//
//               subtitle: Text(
//                 zone.enabled
//                     ? "Enabled"
//                     : "Disabled",
//                 style: TextStyle(
//                   color: zone.enabled
//                       ? Colors.green
//                       : Colors.red,
//                 ),
//               ),
//
//               trailing: Switch(
//                 value: zone.enabled,
//                 activeColor: colors.primary,
//                 onChanged: (value) {
//                   setState(() {
//                     zone.enabled = value;
//                   });
//                   saveZones();
//                 },
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }
// }
