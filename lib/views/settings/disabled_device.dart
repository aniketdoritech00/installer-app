import 'package:di_cqur/constaints/text_containts.dart';
import 'package:di_cqur/views/control_screen.dart';
import 'package:di_cqur/views/settings/add_device_form.dart';
import 'package:di_cqur/widget/floating_action_button.dart';
import 'package:di_cqur/widget/headings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';

import '../../cubits/site/site_cubit.dart';

class DisabledDevices extends StatefulWidget {
  const DisabledDevices({super.key});

  @override
  State<DisabledDevices> createState() => _DisabledDevicesState();
}

class _DisabledDevicesState extends State<DisabledDevices> {
  @override
  void initState() {
    super.initState();
    context.read<SiteCubit>().loadSites();
  }

  Future<void> updateDeviceStatus(String mobile, int isEnable) async {
    context.read<SiteCubit>().updateDeviceStatus(mobile, isEnable);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Disabled Devices'),
        // actions: [
        //   IconButton(
        //     icon: const Icon(Icons.print, color: Colors.white),
        //     onPressed: () {
        //       generatePdf(context, [
        //         AlertReportModel(
        //           site: "Site A",
        //           siteContactNo: "9876543210",
        //           product: "Fire Alarm",
        //           alertTime: "10:30 AM",
        //           resolveTime: "10:45 AM",
        //           resolution: "Issue Fixed",
        //           status: "Closed",
        //           deviceDetails: "Device #123",
        //         ),
        //         AlertReportModel(
        //           site: "Site B - Warehouse",
        //           siteContactNo: "9123456789",
        //           product: "Burglar Alarm",
        //           alertTime: "11:05 AM",
        //           resolveTime: "--",
        //           resolution: "Pending site visit",
        //           status: "Open",
        //           deviceDetails: "Device #221 - Zone 3",
        //         ),
        //         AlertReportModel(
        //           site: "Site C - HQ",
        //           siteContactNo: "9988776655",
        //           product: "CCTV Tampering",
        //           alertTime: "09:15 AM",
        //           resolveTime: "09:40 AM",
        //           resolution: "Camera angle corrected by guard",
        //           status: "Resolved",
        //           deviceDetails: "Device #045 - Cam 6",
        //         ),
        //         AlertReportModel(
        //           site: "Site D - Plant",
        //           siteContactNo: "9090909090",
        //           product: "Smoke Detector",
        //           alertTime: "02:20 PM",
        //           resolveTime: "02:25 PM",
        //           resolution: "False trigger due to dust",
        //           status: "False Alarm",
        //           deviceDetails: "Device #310 - Floor 2",
        //         ),
        //         AlertReportModel(
        //           site: "Site E - Retail Outlet",
        //           siteContactNo: "9871234560",
        //           product: "Panic Button",
        //           alertTime: "06:50 PM",
        //           resolveTime: "--",
        //           resolution: "Awaiting police response",
        //           status: "Escalated",
        //           deviceDetails: "Device #501",
        //         ),
        //         AlertReportModel(
        //           site: "Site F - Office",
        //           siteContactNo: "9001122334",
        //           product: "Door Sensor",
        //           alertTime: "08:00 AM",
        //           resolveTime: "08:05 AM",
        //           resolution: "Staff entered before disarm",
        //           status: "Closed",
        //           deviceDetails: "Device #112 - Main Entrance",
        //         ),
        //         AlertReportModel(
        //           site: "Site G - Branch 2",
        //           siteContactNo: "9223344556",
        //           product: "Motion Sensor",
        //           alertTime: "01:10 AM",
        //           resolveTime: "01:30 AM",
        //           resolution: "Confirmed unauthorized entry, guard dispatched",
        //           status: "Critical",
        //           deviceDetails: "Device #777 - Storeroom",
        //         ),
        //         AlertReportModel(
        //           site: "Site H - ATM Kiosk",
        //           siteContactNo: "9776655443",
        //           product: "Glass Break Sensor",
        //           alertTime: "04:45 PM",
        //           resolveTime: "--",
        //           resolution: "Engineer en route",
        //           status: "In Progress",
        //           deviceDetails: "Device #890",
        //         ),
        //         AlertReportModel(
        //           site: "Site I - Factory",
        //           siteContactNo: "9665544332",
        //           product: "Fire Alarm",
        //           alertTime: "12:00 PM",
        //           resolveTime: "12:50 PM",
        //           resolution:
        //               "Minor electrical short circuit, fixed by electrician",
        //           status: "Resolved",
        //           deviceDetails: "Device #134 - Generator Room",
        //         ),
        //         AlertReportModel(
        //           site: "Site J - School",
        //           siteContactNo: "9554433221",
        //           product: "Burglar Alarm",
        //           alertTime: "11:59 PM",
        //           resolveTime: "--",
        //           resolution: "No response from site contact",
        //           status: "Unresolved",
        //           deviceDetails: "Device #208",
        //         ),
        //         AlertReportModel(
        //           site: "Site K - Hospital Wing",
        //           siteContactNo: "9443322110",
        //           product: "Smoke Detector",
        //           alertTime: "07:25 AM",
        //           resolveTime: "07:30 AM",
        //           resolution: "Acknowledged by duty nurse",
        //           status: "Acknowledged",
        //           deviceDetails: "Device #355 - ICU",
        //         ),
        //         AlertReportModel(
        //           site: "Site L - Bank Branch",
        //           siteContactNo: "9332211009",
        //           product: "Panic Button",
        //           alertTime: "03:33 PM",
        //           resolveTime: "03:36 PM",
        //           resolution: "Test trigger by staff",
        //           status: "Closed",
        //           deviceDetails: "Device #602 - Teller 2",
        //         ),
        //         AlertReportModel(
        //           site: "Site M - Apartment Complex",
        //           siteContactNo: "9221100998",
        //           product: "CCTV Tampering",
        //           alertTime: "10:10 PM",
        //           resolveTime: "--",
        //           resolution: "Investigating power outage on camera line",
        //           status: "Open",
        //           deviceDetails: "Device #048 - Block C Cam 3",
        //         ),
        //         AlertReportModel(
        //           site: "Site N - Data Center",
        //           siteContactNo: "9110099887",
        //           product: "Door Sensor",
        //           alertTime: "05:05 AM",
        //           resolveTime: "05:08 AM",
        //           resolution: "Authorized maintenance access",
        //           status: "Closed",
        //           deviceDetails: "Device #999 - Server Room Door",
        //         ),
        //         AlertReportModel(
        //           site: "Site O - Mall",
        //           siteContactNo: "9009988776",
        //           product: "Motion Sensor",
        //           alertTime: "09:59 PM",
        //           resolveTime: "10:15 PM",
        //           resolution: "Security guard cleared scene, no threat found",
        //           status: "Resolved",
        //           deviceDetails: "Device #470 - Food Court",
        //         ),
        //       ]);
        //     },
        //   ),
        // ],
      ),
      body: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, state) {
          debugPrint("Devices state: $state");

          if (state is SiteLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is SiteError) {
            return const Center(child: Text('Something went wrong'));
          } else if (state is SiteLoaded) {
            final sites = state.sites;

            final enabledSites = sites
                .where((site) => site.isEnable == 0)
                .toList();
            if (enabledSites.isEmpty && sites.isNotEmpty) {
              return const Center(child: Text('No disabled devices found'));
            }
            if (sites.isEmpty) {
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
                          child: ControlScreen(
                            phoneNo: site.simNumber,
                            deviceName: site.siteName,
                          ),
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
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.check_circle, color: Colors.green),
                      onPressed: () {
                        updateDeviceStatus(site.simNumber, 1);
                      },
                    ),
                  ),
                );
              },
            );
          } else if (state is SiteByPhoneLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          return const Center(child: CircularProgressIndicator());
        },
      ),
      floatingActionButton: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, state) {
          if (state is SiteLoaded && state.sites.isNotEmpty) {
            return AppFab(
              label: TextConstaints.add_device_form_title,
              onPressed: () {
                Navigator.push(
                  context,
                  PageTransition(
                    type: PageTransitionType.topToBottom,
                    child: const AddDeviceForm(),
                  ),
                ).then((_) {
                  context.read<SiteCubit>().loadSites();
                });
              },
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
