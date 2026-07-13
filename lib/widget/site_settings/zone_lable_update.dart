import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:di_cqur/cubits/zone_lable/zone_lable_cubit.dart';
import 'package:di_cqur/db/db_model/settings_model/zoneMasterModel.dart';

import '../../views/settings/widgte/appbar_with_subtitle.dart';

class UpdateZoneLabelPage extends StatefulWidget {
  final String siteName;
  final int siteId;
  final String phoneNo;

  const UpdateZoneLabelPage({
    required this.siteId,
    super.key,
    required this.phoneNo,
    required this.siteName,
  });

  @override
  State<UpdateZoneLabelPage> createState() => _UpdateZoneLabelPageState();
}

class _UpdateZoneLabelPageState extends State<UpdateZoneLabelPage> {
  ZoneMasterModel? selectedZone;
  //int? selectedZoneId;
  final TextEditingController _labelController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<ZoneCubit>().loadZones(widget.siteId);
  }

  /// UPDATE LABEL
  void _updateZoneLabel() async {
    final label = _labelController.text.trim();

    if (selectedZone == null || label.isEmpty) {
      _showMsg("Zone & label required", isError: true);
      return;
    }

    final zoneId = selectedZone!.id; // for DB
    final zoneIndex = selectedZone!.zoneIndex; // for API

    if (zoneId == null) {
      _showMsg("Invalid zone", isError: true);
      return;
    }

    try {
      await context.read<ZoneCubit>().updateLabel(zoneId: zoneId, label: label);

      context.read<ControlCubit>().zoneLabelUpdate(
        label,
        (zoneIndex ?? 0).toString().padLeft(2, '0'),
        widget.phoneNo,
      );

      _showMsg("Zone label updated", isError: false);
    } catch (e) {
      _showMsg("Failed to update label", isError: true);
    }
  }

  void _showMsg(String msg, {required bool isError}) {
    final colors = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? colors.error : colors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Update Zone Labels',
          subtitle: '${widget.siteName}',
        ),
        //title: Text("Update Zone Labels ${widget.siteName}", softWrap: true),
      ),
      body: BlocBuilder<ZoneCubit, ZoneState>(
        builder: (context, state) {
          if (state is ZoneLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is! ZoneLoaded) {
            return const SizedBox();
          }

          ///  SORTED ZONES
          final zones = List<ZoneMasterModel>.from(state.zones)
            ..sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));

          ///  ACTIVE ZONES ONLY
          final activeZones = zones
              .where((z) => (z.isActive ?? false))
              .toList();
          if (selectedZone != null) {
            final match = activeZones.where((z) => z.id == selectedZone?.id);

            selectedZone = match.isNotEmpty ? match.first : null;
          }
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colors.primary.withOpacity(0.08),
                  colors.secondary.withOpacity(0.05),
                  colors.surface,
                ],
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  /// HEADER
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: const [
                          Icon(Icons.map_outlined),
                          SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Zone Label Management"),
                                Text("Customize zone labels"),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// FORM
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          ///  NO ACTIVE ZONES
                          if (activeZones.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                "No zones active",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),

                          /// DROPDOWN
                          // DropdownButtonFormField<
                          //     ZoneMasterModel>(
                          //   value: selectedZoneId,
                          //   // value: activeZones.any((z) =>
                          //   // z.id ==
                          //   //     selectedZone?.id)
                          //   //     ? selectedZone
                          //   //     : null,
                          //   isExpanded: true,
                          //   hint:
                          //   const Text("Select Zone"),
                          //   items: activeZones.map((zone) {
                          //     final label =
                          //         zone.zoneLabel;
                          //
                          //     return DropdownMenuItem(
                          //       value: zone,
                          //       child: Text(
                          //         (label != null &&
                          //             label.isNotEmpty)
                          //             ? "${zone.zoneName} - $label"
                          //             : zone.zoneName ??
                          //             "Zone",
                          //       ),
                          //     );
                          //   }).toList(),
                          //   onChanged:
                          //   activeZones.isEmpty
                          //       ? null
                          //       : (zone) {
                          //     if (zone ==
                          //         null) return;
                          //
                          //     setState(() {
                          //       selectedZone =
                          //           zone;
                          //       _labelController
                          //           .text =
                          //           zone.zoneLabel ??
                          //               "";
                          //     });
                          //   },
                          // ),
                          DropdownButtonFormField<ZoneMasterModel>(
                            value: selectedZone,
                            isDense: true,
                            menuMaxHeight: 300,
                            isExpanded: true,
                            hint: const Text("Select Zone"),
                            items: activeZones.map((zone) {
                              return DropdownMenuItem(
                                value: zone,
                                child: Text(
                                  (zone.zoneLabel != null &&
                                          zone.zoneLabel!.isNotEmpty)
                                      ? "${zone.zoneName} - ${zone.zoneLabel}"
                                      : zone.zoneName ?? "Zone",
                                ),
                              );
                            }).toList(),
                            onChanged: activeZones.isEmpty
                                ? null
                                : (zone) {
                                    if (zone == null) return;

                                    setState(() {
                                      selectedZone = zone;
                                      _labelController.text =
                                          zone.zoneLabel ?? "";
                                    });
                                  },
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _labelController,
                            maxLength: 8,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(8),
                            ],
                            onChanged: (value) {
                              if (value.length >= 8) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "You cannot enter more than 8 characters",
                                    ),
                                    duration: Duration(milliseconds: 800),
                                  ),
                                );
                              }
                            },
                            decoration: const InputDecoration(
                              labelText: "New Label",
                              //counterText: "",
                            ),
                          ),

                          // TextField(
                          //   controller: _labelController,
                          //   maxLength: 28,
                          //   enabled: activeZones.isNotEmpty,
                          //   decoration: const InputDecoration(
                          //     labelText: "New Label",
                          //   ),
                          // ),
                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _updateZoneLabel,
                              child: const Text("Update Label"),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// GRID (ALL ZONES)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.7,
                        ),
                    itemCount: zones.length,
                    itemBuilder: (context, index) {
                      final zone = zones[index];
                      final isSelected = selectedZone?.id == zone.id;
                      final bool isActive = zone.isActive ?? false;

                      return GestureDetector(
                        onTap: isActive
                            ? () {
                                setState(() {
                                  selectedZone = zone;
                                  _labelController.text = zone.zoneLabel ?? "";
                                });
                              }
                            : null,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colors.primary.withOpacity(0.12)
                                : colors.surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(zone.zoneName ?? "Zone"),
                              const SizedBox(height: 6),
                              Text(
                                (zone.zoneLabel == null ||
                                        zone.zoneLabel!.isEmpty)
                                    ? "No label"
                                    : zone.zoneLabel!,
                              ),
                              if (!isActive)
                                const Padding(
                                  padding: EdgeInsets.only(top: 6),
                                  child: Text(
                                    "Disabled",
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// import 'package:di_cqur/cubits/controls/controls_cubit.dart';
// import 'package:di_cqur/db/db_model/create_site_model.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import '../../cubits/zone_lable/zone_lable_cubit.dart';
// import '../../db/db_model/settings_model/zoneMasterModel.dart';
// import '../../db/db_model/settings_model/zone_status_check.dart';
// import '../../repository/site_repo.dart';
// import '../../repository/user_repo.dart';
//
// class UpdateZoneLabelPage extends StatefulWidget {
//   final int siteId;
//   final String phoneNo;
//
//   const UpdateZoneLabelPage({
//     required this.siteId,
//     super.key, required this.phoneNo,
//   });
//
//   @override
//   State<UpdateZoneLabelPage> createState() =>
//       _UpdateZoneLabelPageState();
// }
// class _UpdateZoneLabelPageState extends State<UpdateZoneLabelPage> {
//   String? selectedZone;
//   int selectedZoneNumber = 0;
//
//   final UserRepository repository = UserRepository();
//   final SiteRepository siteRepository = SiteRepository();
//
//   final TextEditingController _labelController = TextEditingController();
//
//   int userId = 0;
//   int zoneCount = 0;
//   List<ZoneMasterModel> zones = [];
//
//   @override
//   void initState() {
//     super.initState();
//     context.read<ZoneCubit>().loadZones(widget.siteId);
//    // _initializeData();
//   }
//
//   // Future<void> _initializeData() async {
//   //   // final user = await repository.getFirstUser();
//   //   // final SiteMasterModel? site =
//   //   // await siteRepository.getById(widget.siteId);
//   //   //
//   //   // if (site != null) {
//   //   //   final parsedZoneCount =
//   //   //       int.tryParse(site.numberOfZone) ?? 0;
//   //   //
//   //   //   setState(() {
//   //   //     zoneCount = parsedZoneCount;
//   //   //     zones = List.generate(
//   //   //       zoneCount,
//   //   //           (index) => 'Zone ${index + 1}',
//   //   //     );
//   //   //   });
//   //   // }
//   //   //
//   //   // if (user != null && user.id != null) {
//   //   //   userId = user.id!;
//   //   //   if (mounted) {
//   //       context.read<ZoneCubit>().loadZones(widget.siteId);
//   //     }
//   //   }
//   // }
//   void _updateZoneLabel() async {
//     final label = _labelController.text.trim();
//
//     if (selectedZone == null || label.isEmpty) {
//       _showMsg("Zone & label required", isError: true);
//       return;
//     }
//
//     final cubit = context.read<ZoneCubit>();
//     final state = cubit.state;
//
//     if (state is! ZoneLoaded) {
//       _showMsg("Zones not loaded", isError: true);
//       return;
//     }
//
//     debugPrint(" Searching zone for index: $selectedZoneNumber");
//
//     final zone = state.zones.firstWhere(
//           (z) => z.zoneIndex == selectedZoneNumber,
//       orElse: () => ZoneMasterModel(),
//     );
//
//     final zoneId = zone.id;
//
//     if (zoneId == null) {
//       debugPrint("Zone not found for index: $selectedZoneNumber");
//       _showMsg("Zone not found", isError: true);
//       return;
//     }
//
//     debugPrint("Found zoneId: $zoneId");
//
//     try {
//       /// Use Cubit method directly (clean architecture)
//       await cubit.updateLabel(
//         zoneId: zoneId,
//         label: label,
//       );
//
//       /// Call device/API AFTER DB success
//       context.read<ControlCubit>().zoneLabelUpdate(
//         label,
//         selectedZoneNumber.toString().padLeft(2, '0'),
//         widget.phoneNo,
//       );
//
//       debugPrint(" Zone label updated successfully");
//
//       _showMsg("Zone label updated", isError: false);
//     } catch (e) {
//       debugPrint(" UI updateLabel ERROR: $e");
//       _showMsg("Failed to update label", isError: true);
//     }
//   }
//
//   // void _updateZoneLabel() async {
//   //   if (selectedZone == null ||
//   //       _labelController.text.trim().isEmpty) {
//   //     _showMsg("Zone & label required", isError: true);
//   //     return;
//   //   }
//   //   final state = context.read<ZoneCubit>().state;
//   //
//   //   int? zoneId;
//   //
//   //   if (state is ZoneLoaded) {
//   //     final zone = state.zoneMap[selectedZoneNumber];
//   //     zoneId = zone?.id;
//   //   }
//   //
//   //   final model = ZoneMasterModel(
//   //     id:zoneId ,
//   //     siteId: widget.siteId,
//   //     zoneIndex: selectedZoneNumber, //  IMPORTANT
//   //     zoneName: selectedZone,
//   //     zoneLabel: _labelController.text.trim(),
//   //     isActive: null,
//   //   );
//   //
//   //   await context.read<ZoneCubit>().upsertZoneLabel(
//   //     labelData: model,
//   //   );
//   //
//   //   context.read<ControlCubit>().zoneLabelUpdate(
//   //     _labelController.text.trim(),
//   //     selectedZoneNumber.toString().padLeft(2, '0'),
//   //     widget.phoneNo,
//   //   );
//   //
//   //   _showMsg("Zone label updated", isError: false);
//   // }
//
//   void _showMsg(String msg, {required bool isError}) {
//     final colors = Theme.of(context).colorScheme;
//
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(msg),
//         backgroundColor:
//         isError ? colors.error : colors.primary,
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colors = theme.colorScheme;
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Update Zone Labels"),
//       ),
//       body: BlocBuilder<ZoneCubit, ZoneState>(
//         builder: (context, state) {
//           ///  Map<int, String> (zoneIndex -> label)
//          // final Map<int, String> dbZoneLabels = {};
//
//           if (state is ZoneLoaded) {
//             final zones = List<ZoneMasterModel>.from(state.zones)
//               ..sort((a, b) =>
//                   (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));
//             // for (final zone in state.zones) {
//             //
//             //   final label = zone.zoneLabel;
//             //
//             //   // if (label != null && label.isNotEmpty) {
//             //   //   dbZoneLabels[zone.zoneIndex!] = label;
//             //   // }
//             // }
//
//            // debugPrint(" Loaded labels count: ${dbZoneLabels.length}");
//           }
//
//           if (state is ZoneLoading) {
//             return const Center(
//                 child: CircularProgressIndicator());
//           }
//
//           return Container(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 colors: [
//                   colors.primary.withOpacity(0.08),
//                   colors.secondary.withOpacity(0.05),
//                   colors.surface,
//                 ],
//               ),
//             ),
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(12),
//               child: Column(
//                 children: [
//                   /// HEADER (unchanged)
//                   Card(
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                     ),
//                     child: Padding(
//                       padding: const EdgeInsets.all(20),
//                       child: Row(
//                         children: [
//                           Icon(Icons.map_outlined),
//                           const SizedBox(width: 16),
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment:
//                               CrossAxisAlignment.start,
//                               children: [
//                                 Text("Zone Label Management"),
//                                 Text("Customize zone labels"),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 20),
//
//                   /// FORM
//                   Card(
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                     ),
//                     child: Padding(
//                       padding: const EdgeInsets.all(20),
//                       child: Column(
//                         children: [
//                           DropdownButtonFormField<String>(
//                             value: selectedZone,
//                             isExpanded: true,
//                             hint: const Text("Select Zone"),
//                             items: zones.map((zone) {
//                               final index =
//                                   zones.indexOf(zone) + 1;
//
//                               final label =
//                               dbZoneLabels[index];
//
//                               return DropdownMenuItem(
//                                 value: zone,
//                                 child: Text(
//                                   label != null &&
//                                       label.isNotEmpty
//                                       ? "$zone - $label"
//                                       : zone,
//                                 ),
//                               );
//                             }).toList(),
//                             onChanged: (value) {
//                               if (value == null) return;
//
//                               final index =
//                                   zones.indexOf(value) + 1;
//
//                               setState(() {
//                                 selectedZone = value;
//                                 selectedZoneNumber = index;
//                                 _labelController.text =
//                                     dbZoneLabels[index] ?? '';
//                               });
//                             },
//                           ),
//
//                           const SizedBox(height: 16),
//
//                           TextField(
//                             controller: _labelController,
//                             maxLength: 28,
//                             decoration: const InputDecoration(
//                               labelText: "New Label",
//                             ),
//                           ),
//
//                           const SizedBox(height: 20),
//
//                           SizedBox(
//                             width: double.infinity,
//                             child: ElevatedButton(
//                               onPressed:
//                                 _updateZoneLabel,
//
//                               child:
//                               const Text("Update Label"),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 20),
//
//                   /// GRID
//                   GridView.builder(
//                     shrinkWrap: true,
//                     physics:
//                     const NeverScrollableScrollPhysics(),
//                     gridDelegate:
//                     const SliverGridDelegateWithFixedCrossAxisCount(
//                       crossAxisCount: 2,
//                       childAspectRatio: 1.7,
//                     ),
//                     itemCount: zones.length,
//                     itemBuilder: (context, index) {
//                       final zone = zones[index];
//                       final zoneIndex = index + 1;
//
//                       final label =
//                           dbZoneLabels[zoneIndex] ?? "";
//
//                       final isSelected =
//                           selectedZone == zone;
//
//                       return GestureDetector(
//                         onTap: () {
//                           setState(() {
//                             selectedZone = zone;
//                             selectedZoneNumber =
//                                 zoneIndex;
//                             _labelController.text =
//                                 label;
//                           });
//                         },
//                         child: Container(
//                           padding:
//                           const EdgeInsets.all(12),
//                           decoration: BoxDecoration(
//                             color: isSelected
//                                 ? colors.primary
//                                 .withOpacity(0.12)
//                                 : colors.surface,
//                             borderRadius:
//                             BorderRadius.circular(16),
//                           ),
//                           child: Column(
//                             mainAxisAlignment:
//                             MainAxisAlignment.center,
//                             crossAxisAlignment:
//                             CrossAxisAlignment.start,
//                             children: [
//                               Text(zone),
//                               const SizedBox(height: 6),
//                               Text(
//                                 label.isEmpty
//                                     ? "No label"
//                                     : label,
//                               ),
//                             ],
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }
// class _UpdateZoneLabelPageState
//     extends State<UpdateZoneLabelPage> {
//   String? selectedZone;
//   int selectedZoneNumber = 0;
//
//   final UserRepository repository = UserRepository();
//   final SiteRepository siteRepository = SiteRepository();
//
//   final TextEditingController _labelController =
//   TextEditingController();
//
//   int userId = 0;
//   int zoneCount = 0;
//   List<String> zones = [];
//   List<ZoneSetting> zonesStatus = [];
//   @override
//   void initState() {
//     super.initState();
//     _initializeData();
//   }
//
//   Future<void> _initializeData() async {
//     final user = await repository.getFirstUser();
//     final SiteMasterModel? site =
//     await siteRepository.getById(widget.siteId);
//
//     if (site != null) {
//       final parsedZoneCount =
//           int.tryParse(site.numberOfZone) ?? 0;
//
//       setState(() {
//         zoneCount = parsedZoneCount;
//         zones = List.generate(
//           zoneCount,
//               (index) => 'Zone ${index + 1}',
//         );
//       });
//     }
//
//     if (user != null && user.id != null) {
//       userId = user.id!;
//       if (mounted) {
//         context.read<ZoneCubit>().loadZones(widget.siteId);
//       }
//     }
//   }
//
//   void _updateZoneLabel() async {
//     if (selectedZone == null ||
//         _labelController.text.trim().isEmpty) {
//       _showMsg("Zone & label required", isError: true);
//       return;
//     }
//
//     String zoneNumber =
//     selectedZoneNumber.toString().padLeft(2, '0');
//
//     context.read<ControlCubit>().zoneLabelUpdate(
//       _labelController.text.trim(),
//       zoneNumber,
//       widget.phoneNo,
//     );
//     final model = ZoneMasterModel(
//       panelId: widget.siteId,
//       zoneName: selectedZone??'',
//       zoneLabel: _labelController.text.trim(),
//
//     );
//     await context.read<ZoneCubit>().upsertZoneLabel(
//       labelData:model
//       // simNumber: widget.phoneNo,
//       // userId: userId,
//       // zoneName: selectedZone!,
//       // zoneLabel: _labelController.text.trim(),
//     );
//
//     _showMsg("Zone label updated", isError: false);
//   }
//
//   void _showMsg(String msg, {required bool isError}) {
//     final colors = Theme.of(context).colorScheme;
//
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(msg),
//         backgroundColor:
//         isError ? colors.error : colors.primary,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(12)),
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _labelController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colors = theme.colorScheme;
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Update Zone Labels"),
//       ),
//       body: BlocBuilder<ZoneCubit, ZoneState>(
//         builder: (context, state) {
//           final Map<int?, String> dbZoneLabels = {};
//
//           if (state is ZoneLoaded) {
//             state.zoneMap.forEach((key, value) {
//               dbZoneLabels[key] = value.zoneLabel!;
//             });
//           }
//
//           if (state is ZoneLoading) {
//             return const Center(
//                 child: CircularProgressIndicator());
//           }
//
//           return Container(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 colors: [
//                   colors.primary.withOpacity(0.08),
//                   colors.secondary.withOpacity(0.05),
//                   colors.surface,
//                 ],
//                 begin: Alignment.topCenter,
//                 end: Alignment.bottomCenter,
//               ),
//             ),
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(12),
//               child: Column(
//                 children: [
//                   /// HEADER CARD
//                   Card(
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                     ),
//                     child: Padding(
//                       padding: const EdgeInsets.all(20),
//                       child: Row(
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.all(14),
//                             decoration: BoxDecoration(
//                               color: colors.primary
//                                   .withOpacity(0.15),
//                               shape: BoxShape.circle,
//                             ),
//                             child: Icon(
//                               Icons.map_outlined,
//                               color: colors.primary,
//                             ),
//                           ),
//                           const SizedBox(width: 16),
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment:
//                               CrossAxisAlignment.start,
//                               children: [
//                                 Text(
//                                   "Zone Label Management",
//                                   style: theme
//                                       .textTheme.titleMedium,
//                                 ),
//                                 const SizedBox(height: 4),
//                                 Text(
//                                   "Customize zone labels",
//                                   style: theme.textTheme
//                                       .bodySmall
//                                       ?.copyWith(
//                                       color: colors
//                                           .onSurfaceVariant),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 20),
//
//                   /// MAIN FORM CARD
//                   Card(
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                     ),
//                     child: Padding(
//                       padding: const EdgeInsets.all(20),
//                       child: Column(
//                         children: [
//                           DropdownButtonFormField<String>(
//                             value: selectedZone,
//                             isExpanded: true,
//                             decoration: InputDecoration(
//                               hintText: "Select Zone",
//                               prefixIcon: Icon(
//                                 Icons.location_on_outlined,
//                                 color: colors.primary,
//                               ),
//                             ),
//                             items: zones.map((zone) {
//                               final label =
//                               dbZoneLabels[zone];
//
//                               return DropdownMenuItem(
//                                 value: zone,
//                                 child: Text(
//                                   label != null &&
//                                       label.isNotEmpty
//                                       ? "$zone - $label"
//                                       : zone,
//                                 ),
//                               );
//                             }).toList(),
//                             onChanged: (value) {
//                               if (value == null) return;
//
//                               setState(() {
//                                 selectedZone = value;
//                                 selectedZoneNumber =
//                                     zones.indexOf(value) + 1;
//                                 _labelController.text =
//                                     dbZoneLabels[value] ??
//                                         '';
//                               });
//                             },
//                           ),
//
//                           const SizedBox(height: 16),
//
//                           TextField(
//                             controller: _labelController,
//                             maxLength: 28,
//                             decoration: InputDecoration(
//                               labelText: "New Label",
//                               prefixIcon: Icon(
//                                 Icons.label_outline,
//                                 color: colors.primary,
//                               ),
//                             ),
//                           ),
//
//                           const SizedBox(height: 20),
//
//                           SizedBox(
//                             width: double.infinity,
//                             child: ElevatedButton(
//                               onPressed: _updateZoneLabel,
//                               child:
//                               const Text("Update Label"),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 20),
//
//                   /// GRID VIEW
//                   GridView.builder(
//                     shrinkWrap: true,
//                     physics:
//                     const NeverScrollableScrollPhysics(),
//                     gridDelegate:
//                     const SliverGridDelegateWithFixedCrossAxisCount(
//                       crossAxisCount: 2,
//                       crossAxisSpacing: 12,
//                       mainAxisSpacing: 12,
//                       childAspectRatio: 1.7,
//                     ),
//                     itemCount: zones.length,
//                     itemBuilder: (context, index) {
//                       final zone = zones[index];
//                       final label =
//                           dbZoneLabels[zone] ?? "";
//                       final isSelected =
//                           selectedZone == zone;
//
//                       return GestureDetector(
//                         onTap: () {
//                           setState(() {
//                             selectedZone = zone;
//                             selectedZoneNumber =
//                                 index + 1;
//                             _labelController.text =
//                                 label;
//                           });
//                         },
//                         child: Container(
//                           decoration: BoxDecoration(
//                             color: isSelected
//                                 ? colors.primary
//                                 .withOpacity(0.12)
//                                 : colors.surface,
//                             borderRadius:
//                             BorderRadius.circular(16),
//                             border: Border.all(
//                               color: isSelected
//                                   ? colors.primary
//                                   : colors.outline
//                                   .withOpacity(0.3),
//                             ),
//                           ),
//                           padding:
//                           const EdgeInsets.all(12),
//                           child: Column(
//                             crossAxisAlignment:
//                             CrossAxisAlignment.start,
//                             mainAxisAlignment:
//                             MainAxisAlignment.center,
//                             children: [
//                               Text(
//                                 zone,
//                                 style: const TextStyle(
//                                     fontWeight:
//                                     FontWeight.bold),
//                               ),
//                               const SizedBox(height: 6),
//                               Text(
//                                 label.isEmpty
//                                     ? "No label"
//                                     : label,
//                                 style: TextStyle(
//                                   color: colors
//                                       .onSurfaceVariant,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }

///commented on 08/05/2026
// import 'package:di_cqur/cubits/controls/controls_cubit.dart';
// import 'package:di_cqur/db/db_model/create_site_model.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import '../../cubits/zone_lable/zone_lable_cubit.dart';
// import '../../repository/site_repo.dart';
// import '../../repository/user_repo.dart';
//
// class UpdateZoneLabelPage extends StatefulWidget {
//   final String phoneNo;
//   const UpdateZoneLabelPage({required this.phoneNo , super.key});
//
//   @override
//   State<UpdateZoneLabelPage> createState() => _UpdateZoneLabelPageState();
// }
//
// class _UpdateZoneLabelPageState extends State<UpdateZoneLabelPage> {
//   String? selectedZone;
//   int selectedZoneNumber = 0;
//   final UserRepository repository = UserRepository();
//   final SiteRepository siteRepository = SiteRepository();
//   final TextEditingController _labelController = TextEditingController();
//   int userId = 0;
//   int zoneCount= 0;
//   List<String> zones = [];
//
//   // late final List<String> zones =
//   // List.generate(zoneCount, (index) => 'Zone ${index + 1}');
//
//   @override
//   void initState() {
//     super.initState();
//     _initializeData();
//   }
//   Future<void> _initializeData() async {
//     try {
//       print("Initializing zone label page...");
//
//       final user = await repository.getFirstUser();
//       final SiteMasterModel? site = await siteRepository.getByPhone(widget.phoneNo);
//
//       print("Fetched user: $user");
//       if (site != null) {
//         final parsedZoneCount = int.tryParse(site.numberOfZone) ?? 0;
//
//         setState(() {
//           zoneCount = parsedZoneCount;
//           zones = List.generate(
//             zoneCount,
//                 (index) => 'Zone ${index + 1}',
//           );
//         });
//
//       }
//
//
//       if (user != null && user.id != null) {
//         userId = user.id!;
//
//         print("User ID set to: $userId");
//         print("Phone number: ${widget.phoneNo}");
//
//         if (mounted) {
//           context.read<ZoneCubit>().loadZones(widget.phoneNo);
//         }
//       } else {
//         print("User is null or user.id is null");
//       }
//     } catch (e, stackTrace) {
//       print("Error in _initializeData()");
//       print("Error: $e");
//       print("StackTrace: $stackTrace");
//     }
//   }
//
//   void _updateZoneLabel() async {
//     if (selectedZone == null || _labelController.text.trim().isEmpty) {
//       _showMsg("Zone & label required", isError: true);
//       return;
//     }
//     String zoneNumber = selectedZoneNumber.toString().padLeft(2, '0');
//     final cubit = context.read<ControlCubit>();
//     cubit.zoneLabelUpdate( _labelController.text.trim(),zoneNumber,widget.phoneNo);
//     await context.read<ZoneCubit>().upsertZoneLabel(
//       simNumber:widget.phoneNo,
//       userId: userId,
//       zoneName: selectedZone!,
//       zoneLabel: _labelController.text.trim(),
//     );
//
//     _showMsg("Zone label updated", isError: false);
//   }
//
//   void _showMsg(String msg, {required bool isError}) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Row(
//           children: [
//             Icon(
//               isError ? Icons.error_outline : Icons.check_circle_outline,
//               color: Colors.white,
//               size: 20,
//             ),
//             const SizedBox(width: 10),
//             Expanded(child: Text(msg)),
//           ],
//         ),
//         backgroundColor:
//         isError ? Colors.orange.shade600 : Colors.blue.shade600,
//         behavior: SnackBarBehavior.floating,
//         shape:
//         RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _labelController.dispose();
//     super.dispose();
//   }
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         automaticallyImplyLeading: true,
//         title: const Text(
//           "Update Zone Labels",
//           style: TextStyle(fontWeight: FontWeight.w600),
//         ),
//         elevation: 0,
//         centerTitle: true,
//       ),
//       body: BlocBuilder<ZoneCubit, ZoneState>(
//         builder: (context, state) {
//           final Map<String, String> dbZoneLabels = {};
//
//           if (state is ZoneLoaded) {
//             state.zoneMap.forEach((key, value) {
//               dbZoneLabels[key] = value.zoneLabel;
//             });
//           }
//
//           if (state is ZoneLoading) {
//             return const Center(child: CircularProgressIndicator());
//           }
//
//           return Container(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topCenter,
//                 end: Alignment.bottomCenter,
//                 colors: [
//                   Colors.blue.shade50,
//                   Colors.lightBlue.shade50,
//                   Colors.white,
//                 ],
//               ),
//             ),
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(10),
//               child: Column(
//                 children: [
//                   // ===== HEADER CARD =====
//                   Card(
//                     elevation: 0,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                     ),
//                     color: Colors.white.withOpacity(0.9),
//                     child: Padding(
//                       padding: const EdgeInsets.all(20),
//                       child: Row(
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.all(14),
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 colors: [
//                                   Colors.blue.shade100,
//                                   Colors.lightBlue.shade100,
//                                 ],
//                               ),
//                               shape: BoxShape.circle,
//                             ),
//                             child: const Icon(
//                               Icons.map_outlined,
//                               color: Colors.blue,
//                               size: 30,
//                             ),
//                           ),
//                           const SizedBox(width: 16),
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(
//                                   "Zone Label Management",
//                                   style: TextStyle(
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.w600,
//                                     color: Colors.grey.shade800,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 4),
//                                 Text(
//                                   "Customize zone names and labels for better identification",
//                                   style: TextStyle(
//                                     fontSize: 14,
//                                     color: Colors.grey.shade600,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 24),
//
//                   // ===== MAIN CARD =====
//                   Card(
//                     elevation: 4,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                       side: BorderSide(color: Colors.grey.shade200, width: 1),
//                     ),
//                     child: Padding(
//                       padding: const EdgeInsets.all(24),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           const Text(
//                             "Select Zone",
//                             style: TextStyle(
//                               fontSize: 16,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                           const SizedBox(height: 20),
//
//                           // DropdownButtonFormField<String>(
//                           //   value: selectedZone,
//                           //   isExpanded: true,
//                           //   decoration: InputDecoration(
//                           //     hintText: "Select Zone",
//                           //     prefixIcon: const Icon(
//                           //       Icons.location_on_outlined,
//                           //       color: Colors.blue,
//                           //       size: 28,
//                           //     ),
//                           //     border: OutlineInputBorder(
//                           //         borderRadius: BorderRadius.circular(12)),
//                           //     filled: true,
//                           //     fillColor: Colors.white,
//                           //   ),
//                           //   items: zones.map((zone) {
//                           //     final label = dbZoneLabels[zone];
//                           //     return DropdownMenuItem<String>(
//                           //       value: zone,
//                           //       child: Column(
//                           //         mainAxisSize: MainAxisSize.min,
//                           //
//                           //         crossAxisAlignment:
//                           //         CrossAxisAlignment.start,
//                           //         children: [
//                           //           Text(zone,
//                           //               overflow: TextOverflow.ellipsis,
//                           //               style: const TextStyle(
//                           //                   fontWeight: FontWeight.w600)),
//                           //           if (label != null && label.isNotEmpty)
//                           //             Text(label,
//                           //                 overflow: TextOverflow.ellipsis,
//                           //                 style: TextStyle(
//                           //                     fontSize: 12,
//                           //                     color: Colors.grey.shade600)),
//                           //         ],
//                           //       ),
//                           //     );
//                           //   }).toList(),
//                           //   selectedItemBuilder: (context) {
//                           //     return zones.map((zone) {
//                           //       final label = dbZoneLabels[zone];
//                           //
//                           //       return Text(
//                           //         label != null && label.isNotEmpty
//                           //             ? "$zone - $label"
//                           //             : zone,
//                           //         overflow: TextOverflow.ellipsis,
//                           //         maxLines: 1,
//                           //       );
//                           //     }).toList();
//                           //   },
//                           //   onChanged: (value) {
//                           //     setState(() {
//                           //       selectedZoneNumber=value.indexOf();
//                           //       selectedZone = value;
//                           //       _labelController.text =
//                           //           dbZoneLabels[value] ?? '';
//                           //     });
//                           //   },
//                           // ),
//                           DropdownButtonFormField<String>(
//                             value: selectedZone,
//                             isExpanded: true,
//                             decoration: InputDecoration(
//                               hintText: "Select Zone",
//                               prefixIcon: const Icon(
//                                 Icons.location_on_outlined,
//                                 color: Colors.blue,
//                                 size: 28,
//                               ),
//                               border: OutlineInputBorder(
//                                 borderRadius: BorderRadius.circular(12),
//                               ),
//                               filled: true,
//                               fillColor: Colors.white,
//                             ),
//
//                             /// 🔹 Dropdown Items
//                             items: zones.map((zone) {
//                               final label = dbZoneLabels[zone];
//
//                               return DropdownMenuItem<String>(
//                                 value: zone,
//                                 child: Column(
//                                   mainAxisSize: MainAxisSize.min,
//                                   crossAxisAlignment: CrossAxisAlignment.start,
//                                   children: [
//                                     Text(
//                                       zone,
//                                       overflow: TextOverflow.ellipsis,
//                                       style: const TextStyle(fontWeight: FontWeight.w600),
//                                     ),
//
//                                     if (label != null && label.isNotEmpty)
//                                       Text(
//                                         label,
//                                         overflow: TextOverflow.ellipsis,
//                                         style: TextStyle(
//                                           fontSize: 12,
//                                           color: Colors.grey.shade600,
//                                         ),
//                                       ),
//                                   ],
//                                 ),
//                               );
//                             }).toList(),
//
//                             /// 🔹 Selected Item UI
//                             selectedItemBuilder: (context) {
//                               return zones.map((zone) {
//                                 final label = dbZoneLabels[zone];
//
//                                 return Text(
//                                   label != null && label.isNotEmpty
//                                       ? "$zone - $label"
//                                       : zone,
//                                   overflow: TextOverflow.ellipsis,
//                                   maxLines: 1,
//                                 );
//                               }).toList();
//                             },
//
//                             /// 🔹 On Change
//                             onChanged: (value) {
//                               if (value == null) return;
//
//                               setState(() {
//                                 selectedZone = value;
//
//                                 /// 🔥 Get index of selected zone
//                                 selectedZoneNumber = zones.indexOf(value) + 1;
//
//                                 /// 🔥 Update label field
//                                 _labelController.text = dbZoneLabels[value] ?? '';
//
//                                 /// 🔍 Debug logs
//                                 print("📍 Selected Zone: $value");
//                                 print("🔢 Zone Index: $selectedZoneNumber");
//                                 print("🏷 Label: ${_labelController.text}");
//                               });
//                             },
//                           ),
//                           const SizedBox(height: 24),
//
//                           TextField(
//                             controller: _labelController,
//                             maxLength: 28,
//                             decoration: InputDecoration(
//                               labelText: "New Zone Label",
//                               prefixIcon: const Icon(
//                                   Icons.label_outline_rounded,
//                                   color: Colors.blue),
//                               border: OutlineInputBorder(
//                                   borderRadius: BorderRadius.circular(12)),
//                             ),
//                           ),
//
//                           const SizedBox(height: 20),
//
//                           SizedBox(
//                             width: double.infinity,
//                             height: 56,
//                             child: ElevatedButton(
//                               onPressed: _updateZoneLabel,
//                               style: ElevatedButton.styleFrom(
//                                 shape: RoundedRectangleBorder(
//                                     borderRadius: BorderRadius.circular(16)),
//                               ),
//                               child: const Text("Update Zone Label"),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 24),
//
//                   // ===== ZONES GRID VIEW =====
//                   if (dbZoneLabels.isNotEmpty) ...[
//                     const Padding(
//                       padding: EdgeInsets.symmetric(horizontal: 8),
//                       child: Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Text(
//                             "All Zones",
//                             style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                           Text(
//                             "Tap to select",
//                             style: TextStyle(
//                               fontSize: 12,
//                               color: Colors.grey,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                     const SizedBox(height: 16),
//
//                     // Zones Grid View
//                     GridView.builder(
//                       shrinkWrap: true,
//                       physics: const NeverScrollableScrollPhysics(),
//                       gridDelegate:
//                       const SliverGridDelegateWithFixedCrossAxisCount(
//                         crossAxisCount: 2,
//                         crossAxisSpacing: 12,
//                         mainAxisSpacing: 12,
//                         childAspectRatio: 1.7,
//                       ),
//                       itemCount: zones.length,
//                       itemBuilder: (context, index) {
//                         final zone = zones[index];
//                         final label = dbZoneLabels[zone] ?? "";
//                         final isSelected = selectedZone == zone;
//
//                         return GestureDetector(
//                           onTap: () {
//                             setState(() {
//                               selectedZone = zone;
//                               _labelController.text = dbZoneLabels[zone] ?? '';
//                             });
//                           },
//                           child: Container(
//                             decoration: BoxDecoration(
//                               color: isSelected
//                                   ? Colors.blue.withOpacity(0.15)
//                                   : Colors.white,
//                               borderRadius: BorderRadius.circular(16),
//                               border: Border.all(
//                                 color: isSelected
//                                     ? Colors.blue
//                                     : Colors.grey.shade200,
//                                 width: isSelected ? 2 : 1,
//                               ),
//                             ),
//                             child: Padding(
//                               padding: const EdgeInsets.all(12),
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 mainAxisAlignment: MainAxisAlignment.center,
//                                 children: [
//                                   Row(
//                                     children: [
//                                       Icon(
//                                         label.isNotEmpty
//                                             ? Icons.label_important_outline
//                                             : Icons.location_on_outlined,
//                                         color: label.isNotEmpty
//                                             ? Colors.green
//                                             : Colors.blue,
//                                         size: 16,
//                                       ),
//                                       const SizedBox(width: 6),
//                                       Expanded(
//                                         child: Text(
//                                           zone.replaceFirst('Zone ', 'Z'),
//                                           style: const TextStyle(
//                                             fontWeight: FontWeight.bold,
//                                             fontSize: 15,
//                                           ),
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                   if (label.isNotEmpty) ...[
//                                     const SizedBox(height: 4),
//                                     Text(
//                                       label,
//                                       style: TextStyle(
//                                         color: Colors.grey.shade700,
//                                         fontSize: 18,
//                                         fontWeight: FontWeight.w500,
//                                       ),
//                                       maxLines: 1,
//                                       overflow: TextOverflow.ellipsis,
//                                     ),
//                                   ] else
//                                     const SizedBox(height: 4),
//                                   Text(
//                                     label.isEmpty ? "No label" : "",
//                                     style: TextStyle(
//                                       color: Colors.grey.shade400,
//                                       fontSize: 10,
//                                       fontStyle: FontStyle.italic,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ),
//                         );
//                       },
//                     ),
//                     const SizedBox(height: 20),
//                   ] else ...[
//                     const Center(
//                       child: Padding(
//                         padding: EdgeInsets.all(40),
//                         child: Text(
//                           "No zones loaded yet",
//                           style: TextStyle(
//                             color: Colors.grey,
//                             fontSize: 16,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }

// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
//
// import '../../cubits/zone_lable/zone_lable_cubit.dart';
// import '../../repository/user_repo.dart'; // Add this
//
// class UpdateZoneLabelPage extends StatefulWidget {
//   const UpdateZoneLabelPage({super.key});
//
//   @override
//   State<UpdateZoneLabelPage> createState() => _UpdateZoneLabelPageState();
// }
//
// class _UpdateZoneLabelPageState extends State<UpdateZoneLabelPage> {
//   String? selectedZone;
//   final UserRepository repository =UserRepository();
//   final TextEditingController _labelController = TextEditingController();
//   String userId = "1"; // Replace with your actual auth logic
//
//   final List<String> zones = List.generate(40, (index) => 'Zone ${index + 1}');
//
//   @override
//   void initState() {
//     super.initState();
//     _initializeData();
//   }
//
//   Future<void> _initializeData() async {
//     // 1. Get the user from your repository
//     final users = await repository.getFirstUser();
//
//     if (users?.userId != null) {
//       setState(() {
//         userId = users!.userId;
//       });
//
//       // 2. Tell the Cubit to load zones for this specific user
//       if (mounted) {
//         context.read<ZoneCubit>().loadZones(users!.userId);
//       }
//     }
//   }
//   void _updateZoneLabel() {
//     if (selectedZone == null || _labelController.text.trim().isEmpty) {
//       _showMsg("Zone & label required", isError: true);
//       return;
//     }
//
//     // Call Cubit instead of local service
//     context.read<ZoneCubit>().upsertZoneLabel(
//       userId: userId,
//       zoneName: selectedZone!,
//       zoneLabel: _labelController.text.trim(),
//     );
//
//     _showMsg("Zone label updated", isError: false);
//   }
//
//   void _showMsg(String msg, {required bool isError}) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Row(
//           children: [
//             Icon(
//               isError ? Icons.error_outline : Icons.check_circle_outline,
//               color: Colors.white,
//               size: 20,
//             ),
//             const SizedBox(width: 10),
//             Expanded(child: Text(msg)),
//           ],
//         ),
//         backgroundColor: isError ? Colors.orange.shade600 : Colors.blue.shade600,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _labelController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         automaticallyImplyLeading: true,
//         title: const Text(
//           "Update Zone Labels",
//           style: TextStyle(fontWeight: FontWeight.w600),
//         ),
//         elevation: 0,
//         centerTitle: true,
//       ),
//       body: BlocBuilder<ZoneCubit, ZoneState>(
//         builder: (context, state) {
//           // Extract current labels from Cubit state
//           final Map<String, String> dbZoneLabels = {};
//           if (state is ZoneLoaded) {
//             state.zoneMap.forEach((key, value) {
//               dbZoneLabels[key] = value.zoneLabel;
//             });
//           }
//
//           return Container(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topCenter,
//                 end: Alignment.bottomCenter,
//                 colors: [
//                   Colors.blue.shade50,
//                   Colors.lightBlue.shade50,
//                   Colors.white,
//                 ],
//               ),
//             ),
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.all(10),
//               child: Column(
//                 children: [
//                   // Header Card
//                   Card(
//                     elevation: 0,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                     ),
//                     color: Colors.white.withOpacity(0.9),
//                     child: Padding(
//                       padding: const EdgeInsets.all(20),
//                       child: Row(
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.all(14),
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 colors: [
//                                   Colors.blue.shade100,
//                                   Colors.lightBlue.shade100,
//                                 ],
//                                 begin: Alignment.topLeft,
//                                 end: Alignment.bottomRight,
//                               ),
//                               shape: BoxShape.circle,
//                             ),
//                             child: const Icon(
//                               Icons.map_outlined,
//                               color: Colors.blue,
//                               size: 30,
//                             ),
//                           ),
//                           const SizedBox(width: 16),
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(
//                                   "Zone Label Management",
//                                   style: TextStyle(
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.w600,
//                                     color: Colors.grey.shade800,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 4),
//                                 Text(
//                                   "Customize zone names and icons for better identification",
//                                   style: TextStyle(
//                                     fontSize: 14,
//                                     color: Colors.grey.shade600,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 24),
//
//                   // Main Card
//                   Card(
//                     elevation: 4,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                       side: BorderSide(color: Colors.grey.shade200, width: 1),
//                     ),
//                     child: Container(
//                       decoration: BoxDecoration(
//                         gradient: LinearGradient(
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                           colors: [Colors.white, Colors.blue.shade50],
//                         ),
//                         borderRadius: BorderRadius.circular(20),
//                       ),
//                       child: Padding(
//                         padding: const EdgeInsets.all(24),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               "Select Zone",
//                               style: TextStyle(
//                                 fontSize: 16,
//                                 fontWeight: FontWeight.w600,
//                                 color: Colors.grey.shade800,
//                               ),
//                             ),
//                             const SizedBox(height: 20),
//
//                             // Zone Dropdown
//                             DropdownButtonFormField<String>(
//                               value: selectedZone,
//                               isExpanded: true,
//                               decoration: InputDecoration(
//                                 hintText: "Select Zone",
//                                 prefixIcon: const Icon(
//                                     Icons.location_on_outlined,
//                                     color: Colors.blue,
//                                     size: 28),
//                                 border: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(12)),
//                                 filled: true,
//                                 fillColor: Colors.white,
//                               ),
//                               items: zones.map((zone) {
//                                 final label = dbZoneLabels[zone];
//                                 return DropdownMenuItem<String>(
//                                   value: zone,
//                                   child: Column(
//                                     crossAxisAlignment:
//                                     CrossAxisAlignment.start,
//                                     children: [
//                                       Text(zone,
//                                           style: const TextStyle(
//                                               fontWeight: FontWeight.w600)),
//                                       if (label != null)
//                                         Text(label,
//                                             style: TextStyle(
//                                                 fontSize: 12,
//                                                 color: Colors.grey.shade600)),
//                                     ],
//                                   ),
//                                 );
//                               }).toList(),
//                               onChanged: (value) {
//                                 setState(() {
//                                   selectedZone = value;
//                                   _labelController.text =
//                                       dbZoneLabels[value] ?? '';
//                                 });
//                               },
//                             ),
//
//                             const SizedBox(height: 24),
//
//                             // Current Zone Info
//                             if (selectedZone != null)
//                               Container(
//                                 padding: const EdgeInsets.all(16),
//                                 decoration: BoxDecoration(
//                                   color: Colors.blue.withOpacity(0.05),
//                                   borderRadius: BorderRadius.circular(12),
//                                   border: Border.all(
//                                       color: Colors.blue.withOpacity(0.2)),
//                                 ),
//                                 child: Row(
//                                   children: [
//                                     const CircleAvatar(
//                                         backgroundColor: Colors.blue,
//                                         child: Icon(Icons.location_on_outlined,
//                                             color: Colors.white)),
//                                     const SizedBox(width: 12),
//                                     Expanded(
//                                       child: Column(
//                                         crossAxisAlignment:
//                                         CrossAxisAlignment.start,
//                                         children: [
//                                           const Text("Current Zone Details",
//                                               style: TextStyle(
//                                                   fontWeight: FontWeight.w600)),
//                                           Text(
//                                               "Label: ${dbZoneLabels[selectedZone] ?? 'No Label'}",
//                                               style: TextStyle(
//                                                   color: Colors.grey.shade600)),
//                                         ],
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//
//                             const SizedBox(height: 24),
//                             TextField(
//                               controller: _labelController,
//                               maxLength: 28,
//                               decoration: InputDecoration(
//                                 labelText: "New Zone Label",
//                                 prefixIcon: const Icon(
//                                     Icons.label_outline_rounded,
//                                     color: Colors.blue),
//                                 border: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(12)),
//                               ),
//                             ),
//
//                             const SizedBox(height: 20),
//
//                             SizedBox(
//                               width: double.infinity,
//                               height: 56,
//                               child: ElevatedButton(
//                                 onPressed: _updateZoneLabel,
//                                 style: ElevatedButton.styleFrom(
//                                   shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(16)),
//                                 ),
//                                 child: const Text("Update Zone Label"),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: 32),
//
//                   // Zones Grid View
//                   GridView.builder(
//                     shrinkWrap: true,
//                     physics: const NeverScrollableScrollPhysics(),
//                     gridDelegate:
//                     const SliverGridDelegateWithFixedCrossAxisCount(
//                       crossAxisCount: 2,
//                       crossAxisSpacing: 12,
//                       mainAxisSpacing: 12,
//                       childAspectRatio: 1.7,
//                     ),
//                     itemCount: zones.length,
//                     itemBuilder: (context, index) {
//                       final zone = zones[index];
//                       final label = dbZoneLabels[zone] ?? "No Label";
//                       final isSelected = selectedZone == zone;
//
//                       return GestureDetector(
//                         onTap: () {
//                           setState(() {
//                             selectedZone = zone;
//                             _labelController.text = dbZoneLabels[zone] ?? '';
//                           });
//                         },
//                         child: Container(
//                           decoration: BoxDecoration(
//                             color: isSelected
//                                 ? Colors.blue.withOpacity(0.15)
//                                 : Colors.white,
//                             borderRadius: BorderRadius.circular(16),
//                             border: Border.all(
//                               color: isSelected
//                                   ? Colors.blue
//                                   : Colors.grey.shade200,
//                               width: isSelected ? 2 : 1,
//                             ),
//                           ),
//                           child: Padding(
//                             padding: const EdgeInsets.all(16),
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Row(
//                                   children: [
//                                     const Icon(Icons.location_on_outlined,
//                                         color: Colors.blue, size: 18),
//                                     const SizedBox(width: 8),
//                                     Expanded(
//                                         child: Text(zone,
//                                             style: const TextStyle(
//                                                 fontWeight: FontWeight.bold))),
//                                   ],
//                                 ),
//                                 const SizedBox(height: 8),
//                                 Text(label,
//                                     style: TextStyle(
//                                         color: Colors.grey.shade600,
//                                         fontSize: 12)),
//                               ],
//                             ),
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }
//
// // import 'package:flutter/material.dart';
// //
// // import '../../repository/zone_lable_repo.dart';
// //
// // class UpdateZoneLabelPage extends StatefulWidget {
// //   const UpdateZoneLabelPage({super.key});
// //
// //   @override
// //   State<UpdateZoneLabelPage> createState() => _UpdateZoneLabelPageState();
// // }
// //
// // class _UpdateZoneLabelPageState extends State<UpdateZoneLabelPage> {
// //   String? selectedZone;
// //   final TextEditingController _labelController = TextEditingController();
// //
// //   Map<String, String> dbZoneLabels = {};
// //
// //   // final Map<String, Map<String, dynamic>> zoneData = {
// //   //   "Zone 1": {
// //   //
// //   //     "currentLabel": "Main Entrance",
// //   //
// //   //   },
// //   //   "Zone 2": {
// //   //
// //   //     "currentLabel": "Living Room",
// //   //
// //   //   },
// //   //   "Zone 3": {
// //   //
// //   //     "currentLabel": "Kitchen Area",
// //   //
// //   //   },
// //   //   "Zone 4": {
// //   //
// //   //     "currentLabel": "Master Bedroom",
// //   //
// //   //   },
// //   //   "Zone 5": {
// //   //
// //   //     "currentLabel": "Storage Area",
// //   //
// //   //   },
// //   // };
// //   final List<String> zones =
// //   List.generate(40, (index) => 'Zone ${index + 1}');
// //   @override
// //   void initState() {
// //     super.initState();
// //     _loadZoneLabels();
// //   }
// //
// //   Future<void> _loadZoneLabels() async {
// //     dbZoneLabels = await ZoneService.getAllZoneLabels();
// //     setState(() {});
// //   }
// //   void _updateZoneLabel() async {
// //     if (selectedZone == null || _labelController.text.trim().isEmpty) {
// //       _showMsg("Zone & label required", isError: true);
// //       return;
// //     }
// //
// //     // await ZoneDbService.upsertZoneLabel(
// //     //   selectedZone!,
// //     //   _labelController.text.trim(),
// //     // );
// //
// //     dbZoneLabels[selectedZone!] = _labelController.text.trim();
// //
// //     _showMsg("Zone label updated", isError: false);
// //     setState(() {});
// //   }
// //
// //   void _showMsg(String msg, {required bool isError}) {
// //     ScaffoldMessenger.of(context).showSnackBar(
// //       SnackBar(
// //         content: Row(
// //           children: [
// //             Icon(
// //               isError ? Icons.error_outline : Icons.check_circle_outline,
// //               color: Colors.white,
// //               size: 20,
// //             ),
// //             const SizedBox(width: 10),
// //             Expanded(child: Text(msg)),
// //           ],
// //         ),
// //         backgroundColor: isError
// //             ? Colors.orange.shade600
// //             : Colors.blue.shade600,
// //         behavior: SnackBarBehavior.floating,
// //         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
// //       ),
// //     );
// //   }
// //
// //   // void _showZoneInfoDialog() {
// //   //   if (selectedZone == null) return;
// //   //
// //   //   //final data = zoneData[selectedZone]!;
// //   //
// //   //   showDialog(
// //   //     context: context,
// //   //     builder: (context) => AlertDialog(
// //   //       title: Row(
// //   //         children: [
// //   //           Icon(data['icon'] as IconData, color: data['color'] as Color),
// //   //           const SizedBox(width: 12),
// //   //           Text(selectedZone!),
// //   //         ],
// //   //       ),
// //   //       content: Column(
// //   //         mainAxisSize: MainAxisSize.min,
// //   //         crossAxisAlignment: CrossAxisAlignment.start,
// //   //         children: [
// //   //           Text(
// //   //             "Zone Information",
// //   //             style: TextStyle(
// //   //               fontSize: 16,
// //   //               fontWeight: FontWeight.w600,
// //   //               color: Colors.grey.shade800,
// //   //             ),
// //   //           ),
// //   //           const SizedBox(height: 16),
// //   //           _infoRow("Current Label:", data['currentLabel'] as String),
// //   //           _infoRow("Sensors:", "${data['sensorCount']} devices"),
// //   //           _infoRow("Zone Type:", "Security Zone"),
// //   //           const SizedBox(height: 16),
// //   //           Container(
// //   //             padding: const EdgeInsets.all(12),
// //   //             decoration: BoxDecoration(
// //   //               color: (data['color'] as Color).withOpacity(0.1),
// //   //               borderRadius: BorderRadius.circular(12),
// //   //             ),
// //   //             child: Text(
// //   //               "Labels help identify zones in alerts and notifications.",
// //   //               style: TextStyle(color: Colors.grey.shade600),
// //   //             ),
// //   //           ),
// //   //         ],
// //   //       ),
// //   //       actions: [
// //   //         TextButton(
// //   //           onPressed: () => Navigator.pop(context),
// //   //           child: const Text("Close"),
// //   //         ),
// //   //       ],
// //   //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
// //   //     ),
// //   //   );
// //   // }
// //
// //   Widget _infoRow(String label, String value) {
// //     return Padding(
// //       padding: const EdgeInsets.symmetric(vertical: 6),
// //       child: Row(
// //         children: [
// //           Text(
// //             label,
// //             style: TextStyle(
// //               color: Colors.grey.shade600,
// //               fontWeight: FontWeight.w500,
// //             ),
// //           ),
// //           const SizedBox(width: 8),
// //           Text(
// //             value,
// //             style: TextStyle(
// //               color: Colors.grey.shade800,
// //               fontWeight: FontWeight.w600,
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// //
// //   @override
// //   void dispose() {
// //     _labelController.dispose();
// //     super.dispose();
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       appBar: AppBar(
// //         automaticallyImplyLeading: true,
// //         title: const Text(
// //           "Update Zone Labels",
// //           style: TextStyle(fontWeight: FontWeight.w600),
// //         ),
// //         elevation: 0,
// //         centerTitle: true,
// //       ),
// //       body: Container(
// //         decoration: BoxDecoration(
// //           gradient: LinearGradient(
// //             begin: Alignment.topCenter,
// //             end: Alignment.bottomCenter,
// //             colors: [
// //               Colors.blue.shade50,
// //               Colors.lightBlue.shade50,
// //               Colors.white,
// //             ],
// //           ),
// //         ),
// //         child: SingleChildScrollView(
// //           padding: const EdgeInsets.all(10),
// //           child: Column(
// //             children: [
// //               // Header Card
// //               Card(
// //                 elevation: 0,
// //                 shape: RoundedRectangleBorder(
// //                   borderRadius: BorderRadius.circular(20),
// //                 ),
// //                 color: Colors.white.withOpacity(0.9),
// //                 child: Padding(
// //                   padding: const EdgeInsets.all(20),
// //                   child: Row(
// //                     children: [
// //                       Container(
// //                         padding: const EdgeInsets.all(14),
// //                         decoration: BoxDecoration(
// //                           gradient: LinearGradient(
// //                             colors: [
// //                               Colors.blue.shade100,
// //                               Colors.lightBlue.shade100,
// //                             ],
// //                             begin: Alignment.topLeft,
// //                             end: Alignment.bottomRight,
// //                           ),
// //                           shape: BoxShape.circle,
// //                         ),
// //                         child: const Icon(
// //                           Icons.map_outlined,
// //                           color: Colors.blue,
// //                           size: 30,
// //                         ),
// //                       ),
// //                       const SizedBox(width: 16),
// //                       Expanded(
// //                         child: Column(
// //                           crossAxisAlignment: CrossAxisAlignment.start,
// //                           children: [
// //                             Text(
// //                               "Zone Label Management",
// //                               style: TextStyle(
// //                                 fontSize: 16,
// //                                 fontWeight: FontWeight.w600,
// //                                 color: Colors.grey.shade800,
// //                               ),
// //                             ),
// //                             const SizedBox(height: 4),
// //                             Text(
// //                               "Customize zone names and icons for better identification",
// //                               style: TextStyle(
// //                                 fontSize: 14,
// //                                 color: Colors.grey.shade600,
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                 ),
// //               ),
// //
// //               const SizedBox(height: 24),
// //
// //               // Main Card
// //               Card(
// //                 elevation: 4,
// //                 shape: RoundedRectangleBorder(
// //                   borderRadius: BorderRadius.circular(20),
// //                   side: BorderSide(color: Colors.grey.shade200, width: 1),
// //                 ),
// //                 child: Container(
// //                   decoration: BoxDecoration(
// //                     gradient: LinearGradient(
// //                       begin: Alignment.topLeft,
// //                       end: Alignment.bottomRight,
// //                       colors: [Colors.white, Colors.blue.shade50],
// //                     ),
// //                     borderRadius: BorderRadius.circular(20),
// //                   ),
// //                   child: Padding(
// //                     padding: const EdgeInsets.all(24),
// //                     child: Column(
// //                       crossAxisAlignment: CrossAxisAlignment.start,
// //                       children: [
// //                         // Zone Selection Header
// //                         Row(
// //                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //                           children: [
// //                             Column(
// //                               crossAxisAlignment: CrossAxisAlignment.start,
// //                               children: [
// //                                 Text(
// //                                   "Select Zone",
// //                                   style: TextStyle(
// //                                     fontSize: 16,
// //                                     fontWeight: FontWeight.w600,
// //                                     color: Colors.grey.shade800,
// //                                   ),
// //                                 ),
// //                                 const SizedBox(height: 4),
// //                                 Text(
// //                                   "Choose a zone to update",
// //                                   style: TextStyle(
// //                                     fontSize: 14,
// //                                     color: Colors.grey.shade600,
// //                                   ),
// //                                 ),
// //                               ],
// //                             ),
// //                           ],
// //                         ),
// //
// //                         const SizedBox(height: 20),
// //
// //                         // Zone Dropdown
// //                       DropdownButtonFormField<String>(
// //                         value: selectedZone,
// //                         isExpanded: true,
// //                           decoration: InputDecoration(
// //                             hintText: "Select Zone",
// //                             hintStyle: TextStyle(color: Colors.grey.shade500),
// //                              prefixIcon:
// //                                Icon(
// //                                  Icons.location_on_outlined,
// //                                  color: Colors.blue,
// //                                  // data['icon'] as IconData,
// //                                  // color: data['color'] as Color,
// //                                  size: 28,
// //                                ),
// //
// //                             border: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(
// //                                 color: Colors.grey.shade300,
// //                               ),
// //                             ),
// //                             enabledBorder: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(
// //                                 color: Colors.grey.shade300,
// //                               ),
// //                             ),
// //                             focusedBorder: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(color: Colors.blue),
// //                             ),
// //                             filled: true,
// //                             fillColor: Colors.white,
// //                           ),
// //                         items: zones.map((zone) {
// //                           final label = dbZoneLabels[zone];
// //
// //                           return DropdownMenuItem<String>(
// //                             value: zone,
// //                             child: Column(
// //                               crossAxisAlignment: CrossAxisAlignment.start,
// //                               children: [
// //                                 Text(
// //                                   zone,
// //                                   style: const TextStyle(fontWeight: FontWeight.w600),
// //                                 ),
// //                                 if (label != null)
// //                                   Text(
// //                                     label,
// //                                     style: TextStyle(
// //                                       fontSize: 12,
// //                                       color: Colors.grey.shade600,
// //                                     ),
// //                                   ),
// //                               ],
// //                             ),
// //                           );
// //                         }).toList(),
// //                         onChanged: (value) {
// //                           setState(() {
// //                             selectedZone = value;
// //                             _labelController.text =
// //                                 dbZoneLabels[value] ?? ''; // ← KEY LINE
// //                           });
// //                         },
// //                       ),
// //
// //                         const SizedBox(height: 24),
// //
// //                         // Current Zone Info
// //                         if (selectedZone != null)
// //                           Container(
// //                             padding: const EdgeInsets.all(16),
// //                             decoration: BoxDecoration(
// //                               color:Colors.blue.withOpacity(0.05),
// //                               borderRadius: BorderRadius.circular(12),
// //                               border: Border.all(
// //                                 color:Colors.blue.withOpacity(0.2),
// //                               ),
// //                             ),
// //                             child: Row(
// //                               children: [
// //                                 Container(
// //                                   padding: const EdgeInsets.all(10),
// //                                   decoration: BoxDecoration(
// //                                     color:Colors.blue,
// //                                     shape: BoxShape.circle,
// //                                   ),
// //                                   child: Icon(
// //                                     Icons.location_on_outlined,
// //                                     color: Colors.white,
// //                                     size: 22,
// //                                   ),
// //                                 ),
// //                                 const SizedBox(width: 12),
// //                                 Expanded(
// //                                   child: Column(
// //                                     crossAxisAlignment:
// //                                     CrossAxisAlignment.start,
// //                                     children: [
// //                                       Text(
// //                                         "Current Zone Details",
// //                                         style: TextStyle(
// //                                           fontSize: 14,
// //                                           fontWeight: FontWeight.w600,
// //                                           color: Colors.grey.shade800,
// //                                         ),
// //                                       ),
// //                                       const SizedBox(height: 4),
// //                                       Text(
// //                                         "Label: ${['currentLabel']}",
// //                                         style: TextStyle(
// //                                           color: Colors.grey.shade600,
// //                                           fontSize: 13,
// //                                         ),
// //                                       ),
// //                                     ],
// //                                   ),
// //                                 ),
// //                               ],
// //                             ),
// //                           ),
// //
// //                         if (selectedZone != null) const SizedBox(height: 24),
// //
// //                         // Label Input
// //                         Column(
// //                           crossAxisAlignment: CrossAxisAlignment.start,
// //                           children: [
// //                             Row(
// //                               children: [
// //                                 Text(
// //                                   "New Zone Label",
// //                                   style: TextStyle(
// //                                     fontSize: 16,
// //                                     fontWeight: FontWeight.w600,
// //                                     color: Colors.grey.shade800,
// //                                   ),
// //                                 ),
// //                                 const SizedBox(width: 8),
// //                                 Container(
// //                                   padding: const EdgeInsets.symmetric(
// //                                     horizontal: 8,
// //                                     vertical: 2,
// //                                   ),
// //                                   decoration: BoxDecoration(
// //                                     color: Colors.orange.shade100,
// //                                     borderRadius: BorderRadius.circular(4),
// //                                   ),
// //                                   child: Text(
// //                                     "Required",
// //                                     style: TextStyle(
// //                                       color: Colors.orange.shade800,
// //                                       fontSize: 11,
// //                                       fontWeight: FontWeight.w600,
// //                                     ),
// //                                   ),
// //                                 ),
// //                               ],
// //                             ),
// //                             const SizedBox(height: 4),
// //                             Text(
// //                               "Enter a descriptive name for this zone",
// //                               style: TextStyle(
// //                                 fontSize: 14,
// //                                 color: Colors.grey.shade600,
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //
// //                         const SizedBox(height: 16),
// //
// //                         TextField(
// //                           controller: _labelController,
// //                           maxLength: 28,
// //                           decoration: InputDecoration(
// //                             hintText: "e.g., Main Entrance, Living Room, etc.",
// //                             hintStyle: TextStyle(color: Colors.grey.shade500),
// //                             prefixIcon: Icon(
// //                               Icons.label_outline_rounded,
// //                               color: Colors.blue,
// //                             ),
// //                             border: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(
// //                                 color: Colors.grey.shade300,
// //                               ),
// //                             ),
// //                             enabledBorder: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(
// //                                 color: Colors.grey.shade300,
// //                               ),
// //                             ),
// //                             focusedBorder: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(color: Colors.blue),
// //                             ),
// //                             filled: true,
// //                             fillColor: Colors.white,
// //                             contentPadding: const EdgeInsets.symmetric(
// //                               horizontal: 16,
// //                               vertical: 18,
// //                             ),
// //                           ),
// //                         ),
// //
// //                         const SizedBox(height: 20),
// //
// //                         // Update Button
// //                         SizedBox(
// //                           height: 56,
// //                           child: ElevatedButton(
// //                             onPressed: _updateZoneLabel,
// //                             style: ElevatedButton.styleFrom(
// //                               shape: RoundedRectangleBorder(
// //                                 borderRadius: BorderRadius.circular(16),
// //                               ),
// //                               elevation: 2,
// //                               shadowColor:Colors.blue
// //                                   .withOpacity(0.3),
// //                             ),
// //                             child: Row(
// //                               mainAxisAlignment: MainAxisAlignment.center,
// //                               children: [
// //                                 Icon(Icons.edit_rounded
// //                                 ),
// //                                 const SizedBox(width: 10),
// //                                 const Text(
// //                                   "Update Zone Label",
// //                                   style: TextStyle(
// //                                     fontSize: 16,
// //                                     fontWeight: FontWeight.w600,
// //                                   ),
// //                                 ),
// //                                 if (selectedZone != null) ...[
// //                                   const SizedBox(width: 8),
// //                                   Container(
// //                                     padding: const EdgeInsets.symmetric(
// //                                       horizontal: 10,
// //                                       vertical: 4,
// //                                     ),
// //                                     decoration: BoxDecoration(
// //                                       color: Colors.white.withOpacity(0.2),
// //                                       borderRadius: BorderRadius.circular(12),
// //                                     ),
// //                                     child: Text(
// //                                       selectedZone!,
// //                                       style: const TextStyle(
// //                                         fontSize: 12,
// //                                         fontWeight: FontWeight.w600,
// //                                       ),
// //                                     ),
// //                                   ),
// //                                 ],
// //                               ],
// //                             ),
// //                           ),
// //                         ),
// //
// //                         const SizedBox(height: 16),
// //
// //                         // Info Section
// //                         Container(
// //                           padding: const EdgeInsets.all(16),
// //                           decoration: BoxDecoration(
// //                             color: Colors.blue.shade50,
// //                             borderRadius: BorderRadius.circular(12),
// //                             border: Border.all(color: Colors.blue.shade100),
// //                           ),
// //                           child: Row(
// //                             crossAxisAlignment: CrossAxisAlignment.start,
// //                             children: [
// //                               Icon(
// //                                 Icons.lightbulb_outline_rounded,
// //                                 color: Colors.blue,
// //                                 size: 20,
// //                               ),
// //                               const SizedBox(width: 12),
// //                               Expanded(
// //                                 child: Text(
// //                                   "Use descriptive labels that clearly identify the zone location. "
// //                                       "You can also change the zone icon for better visual identification. "
// //                                       "Labels and icons will appear in alerts, notifications, and reports.",
// //                                   style: TextStyle(
// //                                     color: Colors.blue.shade800,
// //                                     fontSize: 14,
// //                                   ),
// //                                 ),
// //                               ),
// //                             ],
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                   ),
// //                 ),
// //               ),
// //
// //               const SizedBox(height: 32),
// //
// //               // Zones Grid View
// //               Column(
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //                 children: [
// //                   Row(
// //                     children: [
// //                       Icon(Icons.grid_view_rounded, color: Colors.blue),
// //                       const SizedBox(width: 12),
// //                       Text(
// //                         "All Zones",
// //                         style: TextStyle(
// //                           fontSize: 16,
// //                           fontWeight: FontWeight.w600,
// //                           color: Colors.grey.shade800,
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                   const SizedBox(height: 16),
// //                   GridView.builder(
// //                     shrinkWrap: true,
// //                     physics: const NeverScrollableScrollPhysics(),
// //                     gridDelegate:
// //                     const SliverGridDelegateWithFixedCrossAxisCount(
// //                       crossAxisCount: 2,
// //                       crossAxisSpacing: 12,
// //                       mainAxisSpacing: 12,
// //                       childAspectRatio: 1.7,
// //                     ),
// //                     itemCount: zones.length,
// //                     itemBuilder: (context, index) {
// //                       final zone = zones[index];
// //                       final data = zoneData[zone]!;
// //                       final isSelected = selectedZone == zone;
// //
// //                       return GestureDetector(
// //                         onTap: () {
// //                           setState(() {
// //                             selectedZone = zone;
// //                             //selectedIcon = null;
// //                             _labelController.text =
// //                             data['currentLabel'] as String;
// //                           });
// //                         },
// //                         child: Container(
// //                           decoration: BoxDecoration(
// //                             color: isSelected
// //                                 ? Colors.blue.withOpacity(0.15)
// //                                 : Colors.white,
// //                             borderRadius: BorderRadius.circular(16),
// //                             border: Border.all(
// //                               color: isSelected
// //                                   ?Colors.blue
// //                                   : Colors.grey.shade200,
// //                               width: isSelected ? 2 : 1,
// //                             ),
// //                             boxShadow: [
// //                               BoxShadow(
// //                                 color: Colors.black.withOpacity(0.05),
// //                                 blurRadius: 8,
// //                                 offset: const Offset(0, 4),
// //                               ),
// //                             ],
// //                           ),
// //                           child: Padding(
// //                             padding: const EdgeInsets.all(16),
// //                             child: Column(
// //                               crossAxisAlignment: CrossAxisAlignment.start,
// //                               children: [
// //                                 Row(
// //                                   children: [
// //                                     Container(
// //                                       padding: const EdgeInsets.all(6),
// //                                       decoration: BoxDecoration(
// //                                         color: Colors.blue
// //                                             .withOpacity(0.1),
// //                                         shape: BoxShape.circle,
// //                                       ),
// //                                       child: Icon(
// //                                         Icons.location_on_outlined,
// //                                         color: Colors.blue,
// //                                         // data['icon'] as IconData,
// //                                         // color: data['color'] as Color,
// //                                         size: 18,
// //                                       ),
// //                                     ),
// //                                     const SizedBox(width: 8),
// //                                     Expanded(
// //                                       child: Text(
// //                                         zone,
// //                                         style: TextStyle(
// //                                           fontWeight: FontWeight.w600,
// //                                           color: Colors.grey.shade800,
// //                                           fontSize: 14,
// //                                         ),
// //                                         overflow: TextOverflow.ellipsis,
// //                                       ),
// //                                     ),
// //                                   ],
// //                                 ),
// //                                 const SizedBox(height: 8),
// //                                 Text(
// //                                   data['currentLabel'] as String,
// //                                   style: TextStyle(
// //                                     color: Colors.grey.shade600,
// //                                     fontSize: 12,
// //                                   ),
// //                                   maxLines: 2,
// //                                   overflow: TextOverflow.ellipsis,
// //                                 ),
// //                               ],
// //                             ),
// //                           ),
// //                         ),
// //                       );
// //                     },
// //                   ),
// //                 ],
// //               ),
// //
// //               const SizedBox(height: 20),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }
// //
// //
// //
// //
//
//
//
//
//
//
// // import 'package:flutter/material.dart';
// //
// // class UpdateZoneLabelPage extends StatefulWidget {
// //   const UpdateZoneLabelPage({super.key});
// //
// //   @override
// //   State<UpdateZoneLabelPage> createState() => _UpdateZoneLabelPageState();
// // }
// //
// // class _UpdateZoneLabelPageState extends State<UpdateZoneLabelPage> {
// //   String? selectedZone;
// //   final TextEditingController _labelController = TextEditingController();
// //   final Map<String, Map<String, dynamic>> zoneData = {
// //     "Zone 1": {
// //       "icon": Icons.location_on_outlined,
// //       "color": Colors.red,
// //       "currentLabel": "Main Entrance",
// //       "sensorCount": 3,
// //     },
// //     "Zone 2": {
// //       "icon": Icons.home_outlined,
// //       "color": Colors.blue,
// //       "currentLabel": "Living Room",
// //       "sensorCount": 2,
// //     },
// //     "Zone 3": {
// //       "icon": Icons.kitchen_outlined,
// //       "color": Colors.green,
// //       "currentLabel": "Kitchen Area",
// //       "sensorCount": 4,
// //     },
// //     "Zone 4": {
// //       "icon": Icons.bed_outlined,
// //       "color": Colors.purple,
// //       "currentLabel": "Master Bedroom",
// //       "sensorCount": 2,
// //     },
// //     "Zone 5": {
// //       "icon": Icons.warehouse_outlined,
// //       "color": Colors.orange,
// //       "currentLabel": "Storage Area",
// //       "sensorCount": 1,
// //     },
// //   };
// //
// //   final List<String> zones = ["Zone 1", "Zone 2", "Zone 3", "Zone 4", "Zone 5"];
// //
// //   void _updateZoneLabel() {
// //     if (selectedZone == null) {
// //       _showMsg("Please select a zone", isError: true);
// //       return;
// //     }
// //
// //     if (_labelController.text.trim().isEmpty) {
// //       _showMsg("Zone label cannot be empty", isError: true);
// //       return;
// //     }
// //
// //     // 🔥 API call here
// //     debugPrint("Zone: $selectedZone");
// //     debugPrint("New Label: ${_labelController.text}");
// //
// //     _showMsg("Zone label updated successfully", isError: false);
// //
// //     // Update the current label in data
// //     if (selectedZone != null) {
// //       zoneData[selectedZone!]?['currentLabel'] = _labelController.text;
// //     }
// //   }
// //
// //   void _showMsg(String msg, {required bool isError}) {
// //     ScaffoldMessenger.of(context).showSnackBar(
// //       SnackBar(
// //         content: Row(
// //           children: [
// //             Icon(
// //               isError ? Icons.error_outline : Icons.check_circle_outline,
// //               color: Colors.white,
// //               size: 20,
// //             ),
// //             const SizedBox(width: 10),
// //             Expanded(child: Text(msg)),
// //           ],
// //         ),
// //         backgroundColor: isError
// //             ? Colors.orange.shade600
// //             : Colors.green.shade600,
// //         behavior: SnackBarBehavior.floating,
// //         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
// //       ),
// //     );
// //   }
// //
// //   void _showZoneInfoDialog() {
// //     if (selectedZone == null) return;
// //
// //     final data = zoneData[selectedZone]!;
// //
// //     showDialog(
// //       context: context,
// //       builder: (context) => AlertDialog(
// //         title: Row(
// //           children: [
// //             Icon(data['icon'] as IconData, color: data['color'] as Color),
// //             const SizedBox(width: 12),
// //             Text(selectedZone!),
// //           ],
// //         ),
// //         content: Column(
// //           mainAxisSize: MainAxisSize.min,
// //           crossAxisAlignment: CrossAxisAlignment.start,
// //           children: [
// //             Text(
// //               "Zone Information",
// //               style: TextStyle(
// //                 fontSize: 16,
// //                 fontWeight: FontWeight.w600,
// //                 color: Colors.grey.shade800,
// //               ),
// //             ),
// //             const SizedBox(height: 16),
// //             _infoRow("Current Label:", data['currentLabel'] as String),
// //             _infoRow("Sensors:", "${data['sensorCount']} devices"),
// //             _infoRow("Zone Type:", "Security Zone"),
// //             const SizedBox(height: 16),
// //             Container(
// //               padding: const EdgeInsets.all(12),
// //               decoration: BoxDecoration(
// //                 color: (data['color'] as Color).withOpacity(0.1),
// //                 borderRadius: BorderRadius.circular(12),
// //               ),
// //               child: Text(
// //                 "Labels help identify zones in alerts and notifications.",
// //                 style: TextStyle(color: Colors.grey.shade600),
// //               ),
// //             ),
// //           ],
// //         ),
// //         actions: [
// //           TextButton(
// //             onPressed: () => Navigator.pop(context),
// //             child: const Text("Close"),
// //           ),
// //         ],
// //         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
// //       ),
// //     );
// //   }
// //
// //   Widget _infoRow(String label, String value) {
// //     return Padding(
// //       padding: const EdgeInsets.symmetric(vertical: 6),
// //       child: Row(
// //         children: [
// //           Text(
// //             label,
// //             style: TextStyle(
// //               color: Colors.grey.shade600,
// //               fontWeight: FontWeight.w500,
// //             ),
// //           ),
// //           const SizedBox(width: 8),
// //           Text(
// //             value,
// //             style: TextStyle(
// //               color: Colors.grey.shade800,
// //               fontWeight: FontWeight.w600,
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// //
// //   @override
// //   void dispose() {
// //     _labelController.dispose();
// //     super.dispose();
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       appBar: AppBar(
// //         automaticallyImplyLeading: true,
// //         title: const Text(
// //           "Update Zone Labels",
// //           style: TextStyle(fontWeight: FontWeight.w600),
// //         ),
// //         // backgroundColor: Colors.transparent,
// //         elevation: 0,
// //         // foregroundColor: Theme.of(context).colorScheme.primary,
// //         centerTitle: true,
// //       ),
// //       body: Container(
// //         decoration: BoxDecoration(
// //           gradient: LinearGradient(
// //             begin: Alignment.topCenter,
// //             end: Alignment.bottomCenter,
// //             colors: [Colors.green.shade50, Colors.teal.shade50],
// //           ),
// //         ),
// //         child: SingleChildScrollView(
// //           padding: const EdgeInsets.all(10),
// //           child: Column(
// //             children: [
// //               // Header Card
// //               Card(
// //                 elevation: 0,
// //                 shape: RoundedRectangleBorder(
// //                   borderRadius: BorderRadius.circular(20),
// //                 ),
// //                 color: Colors.white.withOpacity(0.9),
// //                 child: Padding(
// //                   padding: const EdgeInsets.all(20),
// //                   child: Row(
// //                     children: [
// //                       Container(
// //                         padding: const EdgeInsets.all(14),
// //                         decoration: BoxDecoration(
// //                           gradient: LinearGradient(
// //                             colors: [
// //                               Colors.green.shade100,
// //                               Colors.teal.shade100,
// //                             ],
// //                             begin: Alignment.topLeft,
// //                             end: Alignment.bottomRight,
// //                           ),
// //                           shape: BoxShape.circle,
// //                         ),
// //                         child: const Icon(
// //                           Icons.map_outlined,
// //                           color: Colors.green,
// //                           size: 30,
// //                         ),
// //                       ),
// //                       const SizedBox(width: 16),
// //                       Expanded(
// //                         child: Column(
// //                           crossAxisAlignment: CrossAxisAlignment.start,
// //                           children: [
// //                             Text(
// //                               "Zone Label Management",
// //                               style: TextStyle(
// //                                 fontSize: 16,
// //                                 fontWeight: FontWeight.w600,
// //                                 color: Colors.grey.shade800,
// //                               ),
// //                             ),
// //                             const SizedBox(height: 4),
// //                             Text(
// //                               "Customize zone names for better identification",
// //                               style: TextStyle(
// //                                 fontSize: 14,
// //                                 color: Colors.grey.shade600,
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                 ),
// //               ),
// //
// //               const SizedBox(height: 24),
// //
// //               // Main Card
// //               Card(
// //                 elevation: 4,
// //                 shape: RoundedRectangleBorder(
// //                   borderRadius: BorderRadius.circular(20),
// //                   side: BorderSide(color: Colors.grey.shade200, width: 1),
// //                 ),
// //                 child: Container(
// //                   decoration: BoxDecoration(
// //                     gradient: LinearGradient(
// //                       begin: Alignment.topLeft,
// //                       end: Alignment.bottomRight,
// //                       colors: [Colors.white, Colors.green.shade50],
// //                     ),
// //                     borderRadius: BorderRadius.circular(20),
// //                   ),
// //                   child: Padding(
// //                     padding: const EdgeInsets.all(24),
// //                     child: Column(
// //                       crossAxisAlignment: CrossAxisAlignment.start,
// //                       children: [
// //                         // Zone Selection Header
// //                         Row(
// //                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //                           children: [
// //                             Column(
// //                               crossAxisAlignment: CrossAxisAlignment.start,
// //                               children: [
// //                                 Text(
// //                                   "Select Zone",
// //                                   style: TextStyle(
// //                                     fontSize: 16,
// //                                     fontWeight: FontWeight.w600,
// //                                     color: Colors.grey.shade800,
// //                                   ),
// //                                 ),
// //                                 const SizedBox(height: 4),
// //                                 Text(
// //                                   "Choose a zone to update",
// //                                   style: TextStyle(
// //                                     fontSize: 14,
// //                                     color: Colors.grey.shade600,
// //                                   ),
// //                                 ),
// //                               ],
// //                             ),
// //                             if (selectedZone != null)
// //                               Container(
// //                                 padding: const EdgeInsets.symmetric(
// //                                   horizontal: 12,
// //                                   vertical: 6,
// //                                 ),
// //                                 decoration: BoxDecoration(
// //                                   color:
// //                                       (zoneData[selectedZone!]?['color']
// //                                                   as Color? ??
// //                                               Colors.grey)
// //                                           .withOpacity(0.1),
// //                                   borderRadius: BorderRadius.circular(12),
// //                                 ),
// //                                 child: Row(
// //                                   mainAxisSize: MainAxisSize.min,
// //                                   children: [
// //                                     Icon(
// //                                       Icons.sensors_rounded,
// //                                       color:
// //                                           zoneData[selectedZone!]?['color']
// //                                               as Color?,
// //                                       size: 16,
// //                                     ),
// //                                     const SizedBox(width: 6),
// //                                     Text(
// //                                       "${zoneData[selectedZone!]?['sensorCount'] ?? 0} sensors",
// //                                       style: TextStyle(
// //                                         color: Colors.grey.shade600,
// //                                         fontSize: 12,
// //                                         fontWeight: FontWeight.w600,
// //                                       ),
// //                                     ),
// //                                   ],
// //                                 ),
// //                               ),
// //                           ],
// //                         ),
// //
// //                         const SizedBox(height: 20),
// //
// //                         // Zone Dropdown
// //                         DropdownButtonFormField<String>(
// //                           value: selectedZone,
// //                           isExpanded: true,
// //                           decoration: InputDecoration(
// //                             hintText: "Select Zone",
// //                             hintStyle: TextStyle(color: Colors.grey.shade500),
// //                             prefixIcon: Icon(
// //                               Icons.location_on_outlined,
// //                               color: Colors.grey.shade600,
// //                             ),
// //                             border: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(
// //                                 color: Colors.grey.shade300,
// //                               ),
// //                             ),
// //                             enabledBorder: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(
// //                                 color: Colors.grey.shade300,
// //                               ),
// //                             ),
// //                             focusedBorder: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(color: Colors.green),
// //                             ),
// //                             filled: true,
// //                             fillColor: Colors.white,
// //                           ),
// //                           items: zones.map((zone) {
// //                             final data = zoneData[zone]!;
// //                             return DropdownMenuItem<String>(
// //                               value: zone,
// //                               child: Row(
// //                                 children: [
// //                                   Container(
// //                                     padding: const EdgeInsets.all(6),
// //                                     decoration: BoxDecoration(
// //                                       color: (data['color'] as Color)
// //                                           .withOpacity(0.1),
// //                                       shape: BoxShape.circle,
// //                                     ),
// //                                     child: Icon(
// //                                       data['icon'] as IconData,
// //                                       color: data['color'] as Color,
// //                                       size: 20,
// //                                     ),
// //                                   ),
// //                                   const SizedBox(width: 12),
// //                                   Text(
// //                                     data['currentLabel'] as String,
// //                                     style: TextStyle(
// //                                       fontWeight: FontWeight.w600,
// //                                       color: Colors.grey.shade800,
// //                                       fontSize: 13,
// //                                     ),
// //                                     maxLines: 1,
// //                                     overflow: TextOverflow.ellipsis,
// //                                   ),
// //                                   // Expanded(
// //                                   //   child: Column(
// //                                   //     crossAxisAlignment:
// //                                   //     CrossAxisAlignment.start,
// //                                   //     children: [
// //                                   //       // Text(
// //                                   //       //   zone,
// //                                   //       //   style: TextStyle(
// //                                   //       //     fontWeight: FontWeight.w600,
// //                                   //       //     color: Colors.grey.shade800,
// //                                   //       //   ),
// //                                   //       // ),
// //                                   //       Text(
// //                                   //         data['currentLabel'] as String,
// //                                   //         style: TextStyle(
// //                                   //           color: Colors.grey.shade600,
// //                                   //           fontSize: 13,
// //                                   //         ),
// //                                   //         maxLines: 1,
// //                                   //         overflow: TextOverflow.ellipsis,
// //                                   //       ),
// //                                   //     ],
// //                                   //   ),
// //                                   // ),
// //                                 ],
// //                               ),
// //                             );
// //                           }).toList(),
// //                           onChanged: (value) {
// //                             setState(() {
// //                               selectedZone = value;
// //                               _labelController.clear();
// //                               if (value != null) {
// //                                 _labelController.text =
// //                                     zoneData[value]?['currentLabel']
// //                                         as String? ??
// //                                     '';
// //                               }
// //                             });
// //                           },
// //                         ),
// //
// //                         const SizedBox(height: 24),
// //
// //                         // Current Zone Info
// //                         if (selectedZone != null)
// //                           Container(
// //                             padding: const EdgeInsets.all(16),
// //                             decoration: BoxDecoration(
// //                               color:
// //                                   (zoneData[selectedZone!]?['color']
// //                                               as Color? ??
// //                                           Colors.grey)
// //                                       .withOpacity(0.05),
// //                               borderRadius: BorderRadius.circular(12),
// //                               border: Border.all(
// //                                 color:
// //                                     (zoneData[selectedZone!]?['color']
// //                                                 as Color? ??
// //                                             Colors.grey)
// //                                         .withOpacity(0.2),
// //                               ),
// //                             ),
// //                             child: Row(
// //                               children: [
// //                                 Container(
// //                                   padding: const EdgeInsets.all(10),
// //                                   decoration: BoxDecoration(
// //                                     color:
// //                                         (zoneData[selectedZone!]?['color']
// //                                                     as Color? ??
// //                                                 Colors.grey)
// //                                             .withOpacity(0.1),
// //                                     shape: BoxShape.circle,
// //                                   ),
// //                                   child: Icon(
// //                                     zoneData[selectedZone!]?['icon']
// //                                         as IconData,
// //                                     color:
// //                                         zoneData[selectedZone!]?['color']
// //                                             as Color?,
// //                                     size: 22,
// //                                   ),
// //                                 ),
// //                                 const SizedBox(width: 12),
// //                                 Expanded(
// //                                   child: Column(
// //                                     crossAxisAlignment:
// //                                         CrossAxisAlignment.start,
// //                                     children: [
// //                                       Text(
// //                                         "Current Zone Details",
// //                                         style: TextStyle(
// //                                           fontSize: 14,
// //                                           fontWeight: FontWeight.w600,
// //                                           color: Colors.grey.shade800,
// //                                         ),
// //                                       ),
// //                                       const SizedBox(height: 4),
// //                                       Text(
// //                                         "Label: ${zoneData[selectedZone!]?['currentLabel']}",
// //                                         style: TextStyle(
// //                                           color: Colors.grey.shade600,
// //                                           fontSize: 13,
// //                                         ),
// //                                       ),
// //                                     ],
// //                                   ),
// //                                 ),
// //                                 IconButton(
// //                                   onPressed: _showZoneInfoDialog,
// //                                   icon: Icon(
// //                                     Icons.info_outline_rounded,
// //                                     color:
// //                                         zoneData[selectedZone!]?['color']
// //                                             as Color?,
// //                                   ),
// //                                 ),
// //                               ],
// //                             ),
// //                           ),
// //
// //                         if (selectedZone != null) const SizedBox(height: 24),
// //
// //                         // Label Input
// //                         Column(
// //                           crossAxisAlignment: CrossAxisAlignment.start,
// //                           children: [
// //                             Row(
// //                               children: [
// //                                 Text(
// //                                   "New Zone Label",
// //                                   style: TextStyle(
// //                                     fontSize: 16,
// //                                     fontWeight: FontWeight.w600,
// //                                     color: Colors.grey.shade800,
// //                                   ),
// //                                 ),
// //                                 const SizedBox(width: 8),
// //                                 Container(
// //                                   padding: const EdgeInsets.symmetric(
// //                                     horizontal: 8,
// //                                     vertical: 2,
// //                                   ),
// //                                   decoration: BoxDecoration(
// //                                     color: Colors.orange.shade100,
// //                                     borderRadius: BorderRadius.circular(4),
// //                                   ),
// //                                   child: Text(
// //                                     "Required",
// //                                     style: TextStyle(
// //                                       color: Colors.orange.shade800,
// //                                       fontSize: 11,
// //                                       fontWeight: FontWeight.w600,
// //                                     ),
// //                                   ),
// //                                 ),
// //                               ],
// //                             ),
// //                             const SizedBox(height: 4),
// //                             Text(
// //                               "Enter a descriptive name for this zone",
// //                               style: TextStyle(
// //                                 fontSize: 14,
// //                                 color: Colors.grey.shade600,
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //
// //                         const SizedBox(height: 16),
// //
// //                         TextField(
// //                           controller: _labelController,
// //                           maxLength: 50,
// //                           decoration: InputDecoration(
// //                             hintText: "e.g., Main Entrance, Living Room, etc.",
// //                             hintStyle: TextStyle(color: Colors.grey.shade500),
// //                             prefixIcon: Icon(
// //                               Icons.label_outline_rounded,
// //                               color: Colors.green,
// //                             ),
// //                             border: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(
// //                                 color: Colors.grey.shade300,
// //                               ),
// //                             ),
// //                             enabledBorder: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(
// //                                 color: Colors.grey.shade300,
// //                               ),
// //                             ),
// //                             focusedBorder: OutlineInputBorder(
// //                               borderRadius: BorderRadius.circular(12),
// //                               borderSide: BorderSide(color: Colors.green),
// //                             ),
// //                             filled: true,
// //                             fillColor: Colors.white,
// //                             contentPadding: const EdgeInsets.symmetric(
// //                               horizontal: 16,
// //                               vertical: 18,
// //                             ),
// //                           ),
// //                         ),
// //
// //                         const SizedBox(height: 8),
// //                         Row(
// //                           mainAxisAlignment: MainAxisAlignment.end,
// //                           children: [
// //                             Text(
// //                               "${_labelController.text.length}/50",
// //                               style: TextStyle(
// //                                 color: _labelController.text.length > 50
// //                                     ? Colors.red
// //                                     : Colors.grey.shade600,
// //                                 fontSize: 12,
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //
// //                         const SizedBox(height: 32),
// //
// //                         // Update Button
// //                         SizedBox(
// //                           height: 56,
// //                           child: ElevatedButton(
// //                             onPressed: _updateZoneLabel,
// //                             style: ElevatedButton.styleFrom(
// //                               backgroundColor: selectedZone != null
// //                                   ? (zoneData[selectedZone!]?['color']
// //                                             as Color? ??
// //                                         Colors.green)
// //                                   : Colors.green,
// //                               foregroundColor: Colors.white,
// //                               shape: RoundedRectangleBorder(
// //                                 borderRadius: BorderRadius.circular(16),
// //                               ),
// //                               elevation: 2,
// //                               shadowColor:
// //                                   (selectedZone != null
// //                                           ? (zoneData[selectedZone!]?['color']
// //                                                     as Color? ??
// //                                                 Colors.green)
// //                                           : Colors.green)
// //                                       .withOpacity(0.3),
// //                             ),
// //                             child: Row(
// //                               mainAxisAlignment: MainAxisAlignment.center,
// //                               children: [
// //                                 const Icon(Icons.edit_rounded),
// //                                 const SizedBox(width: 10),
// //                                 const Text(
// //                                   "Update Zone Label",
// //                                   style: TextStyle(
// //                                     fontSize: 16,
// //                                     fontWeight: FontWeight.w600,
// //                                   ),
// //                                 ),
// //                                 if (selectedZone != null) ...[
// //                                   const SizedBox(width: 8),
// //                                   Container(
// //                                     padding: const EdgeInsets.symmetric(
// //                                       horizontal: 10,
// //                                       vertical: 4,
// //                                     ),
// //                                     decoration: BoxDecoration(
// //                                       color: Colors.white.withOpacity(0.2),
// //                                       borderRadius: BorderRadius.circular(12),
// //                                     ),
// //                                     child: Text(
// //                                       selectedZone!,
// //                                       style: const TextStyle(
// //                                         fontSize: 12,
// //                                         fontWeight: FontWeight.w600,
// //                                       ),
// //                                     ),
// //                                   ),
// //                                 ],
// //                               ],
// //                             ),
// //                           ),
// //                         ),
// //
// //                         const SizedBox(height: 16),
// //
// //                         // Info Section
// //                         Container(
// //                           padding: const EdgeInsets.all(16),
// //                           decoration: BoxDecoration(
// //                             color: Colors.grey.shade50,
// //                             borderRadius: BorderRadius.circular(12),
// //                             border: Border.all(color: Colors.grey.shade200),
// //                           ),
// //                           child: Row(
// //                             crossAxisAlignment: CrossAxisAlignment.start,
// //                             children: [
// //                               Icon(
// //                                 Icons.lightbulb_outline_rounded,
// //                                 color: Colors.orange,
// //                                 size: 20,
// //                               ),
// //                               const SizedBox(width: 12),
// //                               Expanded(
// //                                 child: Text(
// //                                   "Use descriptive labels that clearly identify the zone location. "
// //                                   "Labels will appear in alerts, notifications, and reports.",
// //                                   style: TextStyle(
// //                                     color: Colors.grey.shade600,
// //                                     fontSize: 14,
// //                                   ),
// //                                 ),
// //                               ),
// //                             ],
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                   ),
// //                 ),
// //               ),
// //
// //               const SizedBox(height: 32),
// //
// //               // Zones Grid View
// //               Column(
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //                 children: [
// //                   Row(
// //                     children: [
// //                       const Icon(Icons.grid_view_rounded, color: Colors.green),
// //                       const SizedBox(width: 12),
// //                       Text(
// //                         "All Zones",
// //                         style: TextStyle(
// //                           fontSize: 16,
// //                           fontWeight: FontWeight.w600,
// //                           color: Colors.grey.shade800,
// //                         ),
// //                       ),
// //                     ],
// //                   ),
// //                   const SizedBox(height: 16),
// //                   GridView.builder(
// //                     shrinkWrap: true,
// //                     physics: const NeverScrollableScrollPhysics(),
// //                     gridDelegate:
// //                         const SliverGridDelegateWithFixedCrossAxisCount(
// //                           crossAxisCount: 2,
// //                           crossAxisSpacing: 12,
// //                           mainAxisSpacing: 12,
// //                           childAspectRatio: 1.5,
// //                         ),
// //                     itemCount: zones.length,
// //                     itemBuilder: (context, index) {
// //                       final zone = zones[index];
// //                       final data = zoneData[zone]!;
// //                       final isSelected = selectedZone == zone;
// //
// //                       return GestureDetector(
// //                         onTap: () {
// //                           setState(() {
// //                             selectedZone = zone;
// //                             _labelController.text =
// //                                 data['currentLabel'] as String;
// //                           });
// //                         },
// //                         child: Container(
// //                           decoration: BoxDecoration(
// //                             color: isSelected
// //                                 ? (data['color'] as Color).withOpacity(0.15)
// //                                 : Colors.white,
// //                             borderRadius: BorderRadius.circular(16),
// //                             border: Border.all(
// //                               color: isSelected
// //                                   ? data['color'] as Color
// //                                   : Colors.grey.shade200,
// //                               width: isSelected ? 2 : 1,
// //                             ),
// //                             boxShadow: [
// //                               BoxShadow(
// //                                 color: Colors.black.withOpacity(0.05),
// //                                 blurRadius: 8,
// //                                 offset: const Offset(0, 4),
// //                               ),
// //                             ],
// //                           ),
// //                           child: Padding(
// //                             padding: const EdgeInsets.all(16),
// //                             child: Column(
// //                               crossAxisAlignment: CrossAxisAlignment.start,
// //                               children: [
// //                                 Row(
// //                                   children: [
// //                                     Container(
// //                                       padding: const EdgeInsets.all(6),
// //                                       decoration: BoxDecoration(
// //                                         color: (data['color'] as Color)
// //                                             .withOpacity(0.1),
// //                                         shape: BoxShape.circle,
// //                                       ),
// //                                       child: Icon(
// //                                         data['icon'] as IconData,
// //                                         color: data['color'] as Color,
// //                                         size: 18,
// //                                       ),
// //                                     ),
// //                                     const SizedBox(width: 8),
// //                                     Expanded(
// //                                       child: Text(
// //                                         zone,
// //                                         style: TextStyle(
// //                                           fontWeight: FontWeight.w600,
// //                                           color: Colors.grey.shade800,
// //                                           fontSize: 14,
// //                                         ),
// //                                         overflow: TextOverflow.ellipsis,
// //                                       ),
// //                                     ),
// //                                   ],
// //                                 ),
// //                                 const SizedBox(height: 8),
// //                                 Text(
// //                                   data['currentLabel'] as String,
// //                                   style: TextStyle(
// //                                     color: Colors.grey.shade600,
// //                                     fontSize: 12,
// //                                   ),
// //                                   maxLines: 2,
// //                                   overflow: TextOverflow.ellipsis,
// //                                 ),
// //                                 const Spacer(),
// //                                 Row(
// //                                   children: [
// //                                     Icon(
// //                                       Icons.sensors_rounded,
// //                                       size: 12,
// //                                       color: Colors.grey.shade500,
// //                                     ),
// //                                     const SizedBox(width: 4),
// //                                     Text(
// //                                       "${data['sensorCount']} sensors",
// //                                       style: TextStyle(
// //                                         color: Colors.grey.shade600,
// //                                         fontSize: 11,
// //                                       ),
// //                                     ),
// //                                   ],
// //                                 ),
// //                               ],
// //                             ),
// //                           ),
// //                         ),
// //                       );
// //                     },
// //                   ),
// //                 ],
// //               ),
// //
// //               const SizedBox(height: 20),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }
