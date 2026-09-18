import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/db/db_model/settings_model/zone_master_model.dart';
import 'package:di_cqur/utils/app_exports.dart';
import '../../views/settings/widget/appbar_with_subtitle.dart';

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
          subtitle: widget.siteName,
        ),
        //title: Text("Update Zone Labels ${widget.siteName}", softWrap: true),
      ),
      body: SafeArea(
        child: BlocBuilder<ZoneCubit, ZoneState>(
          builder: (context, state) {
            if (state is ZoneLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is! ZoneLoaded) {
              return const SizedBox();
            }

            if (state.siteId != widget.siteId) {
              context.read<ZoneCubit>().loadZones(widget.siteId);
              return const Center(child: CircularProgressIndicator());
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
                    colors.primary.commonOpacity(0.08),
                    colors.secondary.commonOpacity(0.05),
                    colors.surface,
                  ],
                ),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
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
                                          _labelController.text =
                                              zone.zoneLabel ?? "";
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                  ),

                  /// FORM
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          /// HEADER
                          Row(
                            children: [
                              Icon(Icons.map_outlined),
                              10.horizontalSpace,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Zone Label Management"),
                                    Text(
                                      "Customize zone labels",
                                      style: TextStyle(fontSize: 10),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          10.verticalSpace,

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
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
