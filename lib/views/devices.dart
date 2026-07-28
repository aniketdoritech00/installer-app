import 'package:di_cqur/constants/text_containts.dart';
import 'package:di_cqur/views/control_screen.dart';
import 'package:di_cqur/views/settings/add_device_form.dart';
import 'package:di_cqur/widget/floating_action_button.dart';
import 'package:di_cqur/widget/headings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';

import '../cubits/site/site_cubit.dart';

class Devices extends StatefulWidget {
  const Devices({super.key});

  @override
  State<Devices> createState() => _DevicesState();
}

class _DevicesState extends State<Devices> {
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
        automaticallyImplyLeading: false,
        title: const Text('Devices'),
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
                .where((site) => site.isEnable == 1)
                .toList();
            if (enabledSites.isEmpty && sites.isNotEmpty) {
              return const Center(child: Text('No enabled devices found'));
            }
            if (sites.isEmpty) {
              return Center(
                child: AppFab(
                  label: TextConstants.add_device_form_title,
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
              padding: const EdgeInsets.only(left: 10,right: 10,top: 10,bottom: 140),
              itemCount: enabledSites.length,
              itemBuilder: (context, index) {
                final site = enabledSites[index];

                return InkWell(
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
                  child: Card(
                    elevation: 1,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),

                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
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

                          const SizedBox(width: 12),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                headingWidget(heading: site.siteName),
                                normalTextWidget(
                                  heading:
                                      "Panel: ${site.panelType} UserId: (${site.panelUserID})",
                                ),
                              ],
                            ),
                          ),

                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.blue,
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    PageTransition(
                                      type: PageTransitionType.rightToLeft,
                                      child: AddDeviceForm(
                                        isEdit: true,
                                        site: site,
                                        phone: site.simNumber,
                                      ),
                                    ),
                                  ).then((_) {
                                    context.read<SiteCubit>().loadSites();
                                  });
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.block,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  updateDeviceStatus(
                                    state.sites[index].simNumber,
                                    0,
                                  ); // showAppConfirmationDialog( // context: context, // title: "Delete", // message: "Are you sure?", // okText: "Sure", // cancelText: "No", // onCancel: () { // // Navigator.of(context).pop(); // }, // onOk: () async { // context.read<SiteCubit>().deleteSite(site.id!); // }, // ); },
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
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
            return Padding(
              padding: const EdgeInsets.only(bottom: 80),
              child: AppFab(
                label: TextConstants.add_device_form_title,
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
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
