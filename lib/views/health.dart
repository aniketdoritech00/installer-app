import 'package:another_telephony/telephony.dart';
import 'package:di_cqur/utils/country_code_clener.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';

import '../cubits/device_status/device_status_cubit.dart';
import '../cubits/site/site_cubit.dart';
import '../db/db_model/device_status_model.dart';
import '../repository/user_repo.dart';
import '../utils/formate_date_time.dart';
import 'health_details.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  final UserRepository userRepository = UserRepository();
  int userId = 0;

  @override
  void initState() {
    super.initState();
    _loadUser();
    Future.microtask(() {
      context.read<DeviceStatusCubit>().loadAll();
    });
  }

  Future<void> _loadUser() async {
    final user = await userRepository.getFirstUser();

    if (!mounted) return;

    setState(() {
      userId = user?.id ?? 0;
    });

    debugPrint('[INIT] Loaded userId: $userId');
  }

  // PRIORITY LOGIC
  int getDevicePriority(DeviceStatus device) {
    final battery = device.battery.toLowerCase();
    final mains = device.mainsPower.toLowerCase();

    // Critical
    if (battery.contains('low')) {
      return 0;
    }

    //  Moderate
    if (!mains.contains('yes') && !mains.contains('available')) {
      return 1;
    }

    //  Normal
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Device Health')),

      body: BlocBuilder<SiteCubit, SiteState>(
        builder: (context, siteState) {
          if (siteState is SiteLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (siteState is SiteError) {
            return Center(child: Text(siteState.message));
          }

          if (siteState is SiteLoaded) {
            final sites = [...siteState.sites];
            final enabledSite = sites
                .where((site) => site.isEnable == 1)
                .toList();
            if (enabledSite.isEmpty) {
              return const Center(child: Text('No enabled devices found'));
            }
            if (sites.isEmpty) {
              return const Center(child: Text('No devices found'));
            }

            return BlocBuilder<DeviceStatusCubit, DeviceStatusState>(
              builder: (context, statusState) {
                // final statusMap = {
                //   for (var s in statusState is DeviceStatusLoaded
                //       ? statusState.list
                //       : [])
                //     cleanPhoneNumber(s.phoneNo): s
                // };
                //
                // //  SORT BY PRIORITY
                // sites.sort((a, b) {
                //   final aStatus =
                //       statusMap[cleanPhoneNumber(a.simNumber)] ??
                //           DeviceStatus.empty();
                //
                //   final bStatus =
                //       statusMap[cleanPhoneNumber(b.simNumber)] ??
                //           DeviceStatus.empty();
                //
                //   return getDevicePriority(aStatus)
                //       .compareTo(getDevicePriority(bStatus));
                // });
                Map<String, DeviceStatus> statusMap = {};

                if (statusState is DeviceStatusLoaded) {
                  /// Step 1: sort full list by latest date
                  final sortedList = List<DeviceStatus>.from(statusState.list)
                    ..sort(
                      (a, b) => b.receivedAt.compareTo(a.receivedAt),
                    ); // latest first

                  /// Step 2: keep ONLY latest per phone
                  for (var s in sortedList) {
                    final key = cleanPhoneNumber(s.phoneNo);

                    /// only assign first occurrence (latest)
                    statusMap.putIfAbsent(key, () => s);
                  }
                }

                /// Debug (optional)
                print("---- FINAL STATUS MAP ----");
                statusMap.forEach((k, v) {
                  print("$k -> ${v.systemStatus} @ ${v.receivedAt}");
                });

                /// Step 3: sort sites by priority + date
                enabledSite.sort((a, b) {
                  final aStatus =
                      statusMap[cleanPhoneNumber(a.simNumber)] ??
                      DeviceStatus.empty();

                  final bStatus =
                      statusMap[cleanPhoneNumber(b.simNumber)] ??
                      DeviceStatus.empty();

                  final priorityCompare = getDevicePriority(
                    aStatus,
                  ).compareTo(getDevicePriority(bStatus));

                  /// If same priority → sort by latest date
                  if (priorityCompare == 0) {
                    return bStatus.receivedAt.compareTo(aStatus.receivedAt);
                  }

                  return priorityCompare;
                });
                return ListView.builder(

                  padding: const EdgeInsets.only(left: 14,right: 14, top: 15,bottom: 120),
                  itemCount: enabledSite.length,
                  itemBuilder: (context, index) {
                    final site = enabledSite[index];

                    final deviceStatus =
                        statusMap[cleanPhoneNumber(site.simNumber)] ??
                        DeviceStatus.empty();

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          PageTransition(
                            type: PageTransitionType.rightToLeft,
                            child: HealthDetails(
                              device: deviceStatus,
                              noOfZones: site.numberOfZone,
                              siteName: site.siteName,
                              phoneNo: site.simNumber,
                              userId: userId,
                            ),
                          ),
                        );
                      },
                      child: _HealthCard(
                        siteName: site.siteName,
                        simNumber: site.simNumber,
                        device: deviceStatus,
                        healthStatus: HealthStatus(
                          "label",
                          Icons.add_alarm_rounded,
                          Colors.red,
                        ),
                      ),
                    );
                  },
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

// class _HealthScreenState extends State<HealthScreen> {
//   final UserRepository userRepository = UserRepository();
//   int userId = 0;
//
//   @override
//   void initState() {
//     super.initState();
//     _loadUser();
//     Future.microtask(() {
//       context.read<DeviceStatusCubit>().loadAll();
//     });
//   }
//
//   Future<void> _loadUser() async {
//     final user = await userRepository.getFirstUser();
//
//     if (!mounted) return;
//
//     setState(() {
//       userId = user?.id ?? 0;
//     });
//
//     debugPrint('[INIT] Loaded userId: $userId');
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Device Health')),
//
//       body: BlocBuilder<SiteCubit, SiteState>(
//         builder: (context, siteState) {
//           if (siteState is SiteLoading) {
//             return const Center(child: CircularProgressIndicator());
//           }
//
//           if (siteState is SiteError) {
//             return Center(child: Text(siteState.message));
//           }
//
//           if (siteState is SiteLoaded) {
//             final sites = siteState.sites;
//
//             if (sites.isEmpty) {
//               return const Center(child: Text('No devices found'));
//             }
//
//             return BlocBuilder<DeviceStatusCubit, DeviceStatusState>(
//               builder: (context, statusState) {
//                 return ListView.builder(
//                   padding: const EdgeInsets.all(12),
//                   itemCount: sites.length,
//                   itemBuilder: (context, index) {
//                     final site = sites[index];
//                     final DeviceStatus empty = DeviceStatus.empty();
//                     final deviceStatus = statusState is DeviceStatusLoaded
//                         ? statusState.list.firstWhere(
//                             (e) =>
//                                 cleanPhoneNumber(e.phoneNo) == site.simNumber,
//                             orElse: () => DeviceStatus.empty(),
//                           )
//                         : DeviceStatus.empty();
//
//                     return GestureDetector(
//                       onTap: () {
//                         Navigator.push(
//                           context,
//                           PageTransition(
//                             type: PageTransitionType.rightToLeft,
//                             child: HealthDetails(
//                               device: deviceStatus,
//                               phoneNo: site.simNumber,
//                               user_id: userId,
//                             ),
//                           ),
//                         );
//                       },
//                       child: _HealthCard(
//                         siteName: site.siteName,
//                         simNumber: site.simNumber,
//                         device: deviceStatus != empty
//                             ? deviceStatus
//                             : DeviceStatus(
//                                 phoneNo: "NA",
//                                 mainsPower: "NA",
//                                 solarPower: "NA",
//                                 battery: "NA",
//                                 signal: "NA",
//                                 systemStatus: "NA",
//                                 wiredAlarm: "NA",
//                                 rfAlarm: "NA",
//                                 extAlarm: "NA",
//                                 receivedAt: "NA",
//                               ),
//                         healthStatus: HealthStatus(
//                           "label",
//                           Icons.add_alarm_rounded,
//                           Colors.red,
//                         ),
//                       ),
//                     );
//                   },
//                 );
//               },
//             );
//           }
//
//           return const SizedBox();
//         },
//       ),
//     );
//   }
// }
// int getDevicePriority(DeviceStatus device) {
//   final battery = device.battery.toLowerCase();
//   final mains = device.mainsPower.toLowerCase();
//
//   // 🔴 Critical
//   if (battery.contains('low')) {
//     return 0;
//   }
//
//   // 🟠 Moderate
//   if (!mains.contains('yes') && !mains.contains('available')) {
//     return 1;
//   }
//
//   // 🟢 Normal
//   return 2;
// }
class _HealthCard extends StatelessWidget {
  final String siteName;
  final String simNumber;
  final DeviceStatus device;
  final HealthStatus healthStatus;

  const _HealthCard({
    Key? key,
    required this.simNumber,
    required this.siteName,
    required this.device,
    required this.healthStatus,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    // final signalInfo = getSignalInfoFromString(device.signal);
    final deviceHealth = getDeviceStatusInfo(device);
    final dateTime = formatDateTimeSeparate(device.receivedAt);
    final info = getSystemStatusInfo(device.systemStatus);

    return IntrinsicHeight(
      child: Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: theme.shadowColor.withOpacity(0.15),
                blurRadius: 20,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(
              color: deviceHealth.color, // theme.dividerColor,
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment
                .stretch, // Key: stretches children to max height
            children: [
              // The Side Indicator
              Container(
                width: 8,
                decoration: BoxDecoration(
                  color: deviceHealth.color,
                  // Only rounding the left side to sit flush against the card edge
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 🔹 SITE NAME
                      Expanded(
                        flex: 3,
                        child: Text(
                          siteName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                          softWrap: true,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      const SizedBox(width: 10),

                      // 🔹 TIME
                      Column(
                        children: [
                          //  DATE
                          Text(
                            formatDateOnly(dateTime['date'] ?? ''),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dateTime['time'] ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.9,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // const SizedBox(width: 10),
                      //
                      // //  DATE
                      // Text(
                      //   formatDateOnly(dateTime['date'] ?? ''),
                      //   style: TextStyle(
                      //     fontWeight: FontWeight.bold,
                      //     fontSize: 12,
                      //     color: theme.colorScheme.onSurface,
                      //   ),
                      // ),
                      const SizedBox(width: 12),

                      // 🔹 SYSTEM STATUS ICON + TEXT
                      Icon(info.icon, color: info.color, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        info.label,
                        style: TextStyle(color: info.color, fontSize: 12),
                      ),

                      const SizedBox(width: 12),

                      // 🔹 DEVICE STATUS ICON + TEXT
                      Icon(
                        deviceHealth.icon,
                        color: deviceHealth.color,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        deviceHealth.label,
                        style: TextStyle(
                          color: deviceHealth.color,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

SystemStatusInfo getSystemStatusInfo(String status) {
  final upperStatus = status.toUpperCase().trim();

  print("Status of system info $upperStatus");

  if (upperStatus.contains('ARMED:')) {
    return SystemStatusInfo(
      label: 'Armed',
      color: Colors.red,
      icon: Icons.lock,
      description: 'System is armed',
    );
  }

  if (upperStatus.contains('DISARMED')) {
    return SystemStatusInfo(
      label: 'Disarmed',
      color: Colors.green,
      icon: Icons.lock_open,
      description: 'System is disarmed',
    );
  }

  if (upperStatus.contains('PANIC')) {
    return SystemStatusInfo(
      label: 'Panic',
      color: Colors.deepOrange,
      icon: Icons.warning,
      description: 'Emergency triggered',
    );
  }

  if (upperStatus.contains('RESET')) {
    return SystemStatusInfo(
      label: 'Reset',
      color: Colors.blue,
      icon: Icons.restart_alt,
      description: 'System reset recently',
    );
  }

  return SystemStatusInfo(
    label: 'Unknown',
    color: Colors.grey,
    icon: Icons.help_outline,
    description: 'Unknown status',
  );
}
// SystemStatusInfo getSystemStatusInfo(String status) {
//   print("Status of system info ${status}");
//   switch (status.toUpperCase()) {
//
//     case 'ARMED:':
//       print("Status of system info ${status}");
//       return SystemStatusInfo(
//         label: 'Armed',
//         color: Colors.red,
//         icon: Icons.lock,
//         description: 'System is armed',
//       );
//
//     case 'DISARMED':
//       return SystemStatusInfo(
//         label: 'Disarmed',
//         color: Colors.green,
//         icon: Icons.lock_open,
//         description: 'System is disarmed',
//       );
//
//     case 'PANIC':
//       return SystemStatusInfo(
//         label: 'Panic',
//         color: Colors.deepOrange,
//         icon: Icons.warning,
//         description: 'Emergency triggered',
//       );
//
//     case 'RESET':
//       return SystemStatusInfo(
//         label: 'Reset',
//         color: Colors.blue,
//         icon: Icons.restart_alt,
//         description: 'System reset recently',
//       );
//
//     default:
//       print("Status of system info ${status}");
//       return SystemStatusInfo(
//         label: 'Unknown',
//         color: Colors.grey,
//         icon: Icons.help_outline,
//         description: 'Unknown status',
//       );
//   }
// }

class SystemStatusInfo {
  final String label;
  final Color color;
  final IconData icon;
  final String description;

  SystemStatusInfo({
    required this.label,
    required this.color,
    required this.icon,
    required this.description,
  });
}

IconData getSystemStatusIcon(String systemStatus) {
  switch (systemStatus.toUpperCase()) {
    case 'ARMED':
      return Icons.lock;

    case 'DISARMED':
      return Icons.lock_open;

    case 'PANIC':
      return Icons.warning; // 🚨 panic alert

    case 'RESET':
      return Icons.restart_alt; // 🔄 system reset

    default:
      return Icons.help_outline;
  }
}

DeviceStatusInfo getDeviceStatusInfo(DeviceStatus device) {
  final battery = device.battery.toLowerCase();
  final mains = device.mainsPower.toLowerCase();

  // 🔴 Critical → battery low
  if (battery.contains('low')) {
    return DeviceStatusInfo(
      label: 'Critical',
      color: Colors.red,
      description: 'Battery is low',
      icon: Icons.warning,
    );
  }

  // 🟠 Moderate → mains power not available
  if (!mains.contains('yes') && !mains.contains('available')) {
    return DeviceStatusInfo(
      label: 'Moderate',
      color: Colors.orange,
      description: 'Running on backup power',
      icon: Icons.battery_alert,
    );
  }

  // 🟢 Normal
  return DeviceStatusInfo(
    label: 'Normal',
    color: Colors.green,
    description: 'System operating normally',
    icon: Icons.check_circle,
  );
}

class DeviceStatusInfo {
  final String label;
  final Color color;
  final String description;
  final IconData icon;

  DeviceStatusInfo({
    required this.label,
    required this.color,
    required this.description,
    required this.icon,
  });
}
// class _HealthCard extends StatelessWidget {
//   final String siteName;
//   final String simNumber;
//   final DeviceStatus device;
//   final HealthStatus healthStatus;
//
//   const _HealthCard({
//     Key? key,
//     required this.simNumber,
//     required this.siteName,
//     required this.device,
//     required this.healthStatus,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final primaryColor = theme.colorScheme.primary;
//     final signalInfo = getSignalInfoFromString(device.signal);
//     final dateTime = formatDateTimeSeparate(device.receivedAt);
//
//     return IntrinsicHeight(
//       child: Container(
//         clipBehavior: Clip.antiAlias,
//         decoration: BoxDecoration(
//           color: theme.colorScheme.surface,
//           borderRadius: BorderRadius.circular(20),
//           boxShadow: [
//             BoxShadow(
//               color: theme.shadowColor.withOpacity(0.15),
//               blurRadius: 20,
//               offset: const Offset(0, 5),
//             ),
//           ],
//           border: Border.all(color: theme.dividerColor, width: 1),
//         ),
//         child: Row(
//           crossAxisAlignment: CrossAxisAlignment
//               .stretch, // Key: stretches children to max height
//           children: [
//             // The Side Indicator
//             Container(
//               width: 8,
//               decoration: BoxDecoration(
//                 color: signalInfo.color,
//                 // Only rounding the left side to sit flush against the card edge
//                 borderRadius: const BorderRadius.only(
//                   topLeft: Radius.circular(20),
//                   bottomLeft: Radius.circular(20),
//                 ),
//               ),
//             ),
//             Expanded(
//               child: Padding(
//                 padding: const EdgeInsets.all(20),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         // Container(
//                         //   width: 56,
//                         //   height: 56,
//                         //   decoration: BoxDecoration(
//                         //     gradient: LinearGradient(
//                         //       begin: Alignment.topLeft,
//                         //       end: Alignment.bottomRight,
//                         //       colors: [
//                         //         primaryColor.withOpacity(0.15),
//                         //         primaryColor.withOpacity(0.05),
//                         //       ],
//                         //     ),
//                         //     borderRadius: BorderRadius.circular(16),
//                         //   ),
//                         //   child: Icon(
//                         //     Icons.device_hub,
//                         //     color: primaryColor,
//                         //     size: 28,
//                         //   ),
//                         // ),
//                         //
//                         // const SizedBox(width: 16),
//
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 siteName,
//                                 style: TextStyle(
//                                   fontSize: 18,
//                                   fontWeight: FontWeight.w600,
//                                   color: theme.colorScheme.onSurface,
//                                 ),
//                                 maxLines: 1,
//                                 overflow: TextOverflow.ellipsis,
//                               ),
//                               const SizedBox(height: 4),
//                               Text(
//                                 device.systemStatus,
//                                 style: TextStyle(
//                                   fontSize: 14,
//                                   color: theme.colorScheme.onSurfaceVariant,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//
//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.end,
//                           children: [
//                             Container(
//                               padding: const EdgeInsets.all(8),
//                               decoration: BoxDecoration(
//                                 color: signalInfo.color.withOpacity(0.1),
//                                 shape: BoxShape.circle,
//                               ),
//                               child: buildSignalIconFromString(
//                                 device.signal,
//                                 size: 22,
//                               ),
//                             ),
//                             const SizedBox(height: 4),
//                             Text(
//                               signalInfo.label,
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 fontWeight: FontWeight.w600,
//                                 color: signalInfo.color,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//
//                     const SizedBox(height: 16),
//
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.sync,
//                               size: 20,
//                               color: theme.colorScheme.onSurfaceVariant,
//                             ),
//                             const SizedBox(width: 6),
//                             Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text('Received: ${dateTime['time']}'),
//                                 Text(
//                                   '${dateTime['date']}',
//                                   style: TextStyle(
//                                     fontWeight: FontWeight.bold,
//                                     color: theme.colorScheme.onSurface,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ],
//                         ),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 6,
//                           ),
//                           decoration: BoxDecoration(
//                             color: primaryColor.withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: Row(
//                             children: [
//                               Text(
//                                 'Details',
//                                 style: TextStyle(
//                                   fontSize: 13,
//                                   fontWeight: FontWeight.w500,
//                                   color: primaryColor,
//                                 ),
//                               ),
//                               const SizedBox(width: 4),
//                               Icon(
//                                 Icons.arrow_forward_ios,
//                                 size: 12,
//                                 color: primaryColor,
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

class HealthStatus {
  final String label;
  final IconData icon;
  final Color color;

  HealthStatus(this.label, this.icon, this.color);
}

HealthStatus getHealthStatus(String status) {
  switch (status.toLowerCase()) {
    case 'optimal':
    case 'strong':
      return HealthStatus('Optimal', Icons.check_circle, Colors.green);

    case 'good':
      return HealthStatus('Good', Icons.info, Colors.blue);

    case 'fair':
      return HealthStatus('Fair', Icons.warning, Colors.orange);

    case 'poor':
    case 'weak':
      return HealthStatus('Poor', Icons.error, Colors.red);

    default:
      return HealthStatus('Unknown', Icons.help_outline, Colors.grey);
  }
}

class SignalInfo {
  final String label;
  final Color color;
  final String description;
  final IconData icon;

  SignalInfo({
    required this.label,
    required this.color,
    required this.description,
    required this.icon,
  });
}

SignalInfo getSignalInfoFromString(String signalStatus) {
  switch (signalStatus.toLowerCase()) {
    case 'excellent':
    case 'strong':
      return SignalInfo(
        label: 'Excellent',
        color: Colors.green,
        description: 'Strong and stable connection',
        icon: Icons.signal_cellular_4_bar,
      );

    case 'good':
      return SignalInfo(
        label: 'Good',
        color: Colors.greenAccent,
        description: 'Reliable connection',
        icon: Icons.signal_cellular_alt,
      );

    case 'fair':
      return SignalInfo(
        label: 'Fair',
        color: Colors.orange,
        description: 'Moderate connection',
        icon: Icons.signal_cellular_alt_2_bar,
      );

    case 'poor':
    case 'weak':
      return SignalInfo(
        label: 'Poor',
        color: Colors.red,
        description: 'Poor connection',
        icon: Icons.signal_cellular_alt_1_bar,
      );

    case 'no signal':
    case 'none':
      return SignalInfo(
        label: 'No Signal',
        color: Colors.red,
        description: 'No connection',
        icon: Icons.signal_cellular_off,
      );

    default:
      return SignalInfo(
        label: 'Unknown',
        color: Colors.grey,
        description: 'Signal status unavailable',
        icon: Icons.help_outline,
      );
  }
}

Widget buildSignalIconFromString(String signalStatus, {double size = 24}) {
  final signalInfo = getSignalInfoFromString(signalStatus);

  return Icon(signalInfo.icon, size: size, color: signalInfo.color);
}

// import 'package:another_telephony/telephony.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:page_transition/page_transition.dart';
// import '../cubits/device_status/device_status_cubit.dart';
// import '../cubits/site/site_cubit.dart';
// import '../db/db_model/device_status_mosel.dart';
// import '../utils/formate_date_time.dart';
// import '../widget/quick_controll_button.dart';
// import 'health_details.dart';
//
// class HealthScreen extends StatefulWidget {
//   const HealthScreen({super.key});
//
//   @override
//   State<HealthScreen> createState() => _HealthScreenState();
// }
//
// class _HealthScreenState extends State<HealthScreen> {
//   final Telephony _telephony = Telephony.instance;
//   String phone = '9212346190';
//   String? _responseMessage;
//
//   @override
//   void initState() {
//     super.initState();
//     // _startListeningSms();
//   }
//
//   Future<bool> _hasPermission() async {
//     return await _telephony.requestPhoneAndSmsPermissions ?? false;
//   }
//
//
//   Future<void> _sendStatusSms(String phone) async {
//     await _telephony.requestPhoneAndSmsPermissions;
//
//     await _telephony.sendSms(
//       to: phone,
//       message: "STATUS",
//     );
//
//     _telephony.listenIncomingSms(
//       onNewMessage: (SmsMessage message) {
//         final status = parseSmsResponse(phone, message.body!);
//         context.read<DeviceStatusCubit>().saveStatus(status);
//       },
//       listenInBackground: false,
//     );
//   }
//   // void _startListeningSms() async {
//   //   final hasPermission = await _hasPermission();
//   //
//   //   if (!hasPermission) {
//   //     return;
//   //   }
//   //   _telephony.listenIncomingSms(
//   //     onNewMessage: (SmsMessage message) {
//   //       final deviceStatus = parseSmsResponse(phone, message.body!);
//   //       context.read<DeviceStatusCubit>().saveStatus(deviceStatus);
//   //       setState(() {
//   //         _responseMessage = message.body;
//   //       });
//   //     },
//   //     listenInBackground: false,
//   //   );
//   // }
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Device Health')),
//
//       body: BlocBuilder<SiteCubit, SiteState>(
//         builder: (context, siteState) {
//           if (siteState is SiteLoading) {
//             return const Center(child: CircularProgressIndicator());
//           }
//
//           if (siteState is SiteError) {
//             return Center(child: Text(siteState.message));
//           }
//
//           if (siteState is SiteLoaded) {
//             final sites = siteState.sites;
//
//             if (sites.isEmpty) {
//
//               return const Center(child: Text('No devices found'));
//             }
//
//             return BlocBuilder<DeviceStatusCubit, DeviceStatusState>(
//               builder: (context, statusState) {
//                 return ListView.builder(
//                   padding: const EdgeInsets.all(12),
//                   itemCount: sites.length,
//                   itemBuilder: (context, index) {
//                     final site = sites[index];
//
//
//                     final deviceStatus = statusState is DeviceStatusLoaded
//                         ? statusState.list
//                         .where((e) => e.phoneNo == site.simNumber)
//                         .toList()
//                         : [];
//                     //final health = getHealthStatus(deviceStatus);
//                     return GestureDetector(
//                     onTap: () {
//                       Navigator.push(
//                         context,
//                         PageTransition(
//                           type: PageTransitionType.rightToLeft,
//                           child:  HealthDetails(phoneNo: site.simNumber),
//                         ),
//                       );
//                     },
//                       child: _HealthCard(
//                         siteName: site.siteName,
//                         simNumber: site.simNumber,
//                         device: deviceStatus.isNotEmpty
//                             ? deviceStatus.first
//                             : DeviceStatus(phoneNo: "NA", mainsPower: "NA", solarPower: "NA", battery: "NA",
//                             signal: "NA",
//                             systemStatus: "NA",
//                             wiredAlarm: "NA",
//                             rfAlarm: "NA",
//                             extAlarm: "NA",
//                             receivedAt: "NA"),
//                         healthStatus: HealthStatus("label", Icons.add_alarm_rounded, Colors.red),
//
//                        // onSync: () => _sendStatusSms(site.simNumber),
//                       ),
//                     );
//                   },
//                 );
//               },
//             );
//           }
//
//           return const SizedBox();
//         },
//       ),
//     );
//   }
// }
//
//
//
// class _HealthCard extends StatelessWidget {
//   final String siteName;
//   final String simNumber;
//   final DeviceStatus device;
//   final HealthStatus healthStatus;
//
//   const _HealthCard({
//     Key? key,
//     required this.simNumber,
//     required this.siteName,
//     required this.device,
//     required this.healthStatus,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final primaryColor = theme.colorScheme.primary;
//     final signalStrength = int.tryParse(device.signal) ?? 0;
//     final signalInfo = getSignalInfoFromString(device.signal);
//     final dateTime = formatDateTimeSeparate(device.receivedAt);
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 20,
//             offset: const Offset(0, 10),
//           ),
//         ],
//         border: Border.all(color: Colors.grey.shade200, width: 1),
//       ),
//       child: Stack(
//         children: [
//           // Status Indicator
//           Positioned(
//             left: 0,
//             top: 0,
//             bottom: 0,
//             child: Container(
//               width: 6,
//               decoration: BoxDecoration(
//                 color: signalInfo.color,
//                 borderRadius: const BorderRadius.only(
//                   topLeft: Radius.circular(20),
//                   bottomLeft: Radius.circular(20),
//                 ),
//               ),
//             ),
//           ),
//
//           Padding(
//             padding: const EdgeInsets.all(20),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Header Row
//                 Row(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // Device Icon
//                     Container(
//                       width: 56,
//                       height: 56,
//                       decoration: BoxDecoration(
//                         gradient: LinearGradient(
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                           colors: [
//                             primaryColor.withOpacity(0.15),
//                             primaryColor.withOpacity(0.05),
//                           ],
//                         ),
//                         borderRadius: BorderRadius.circular(16),
//                       ),
//                       child: Icon(
//                         Icons.device_hub,
//                         color: primaryColor,
//                         size: 28,
//                       ),
//                     ),
//
//                     const SizedBox(width: 16),
//
//                     // Device Info
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             siteName,
//                             style: const TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.w600,
//                               color: Colors.black87,
//                             ),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                           const SizedBox(height: 4),
//                           Text(
//                             device.systemStatus,
//                             style: TextStyle(
//                               fontSize: 14,
//                               color: Colors.grey.shade600,
//                             ),
//                           ),
//                           const SizedBox(height: 8),
//
//                         ],
//                       ),
//                     ),
//
//                     // Signal Strength
//                     Column(
//                       crossAxisAlignment: CrossAxisAlignment.end,
//                       children: [
//                         Container(
//                           padding: const EdgeInsets.all(8),
//                           decoration: BoxDecoration(
//                             color: signalInfo.color.withOpacity(0.1),
//                             shape: BoxShape.circle,
//                           ),
//                           child: buildSignalIconFromString(
//                             device.signal,
//                             size: 22,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           signalInfo.label,
//                           style: TextStyle(
//                             fontSize: 12,
//                             fontWeight: FontWeight.w600,
//                             color: signalInfo.color,
//                           ),
//                         ),
//                         // Text(
//                         //   '${signalStrength}dB',
//                         //   style: TextStyle(
//                         //     fontSize: 10,
//                         //     color: Colors.grey.shade600,
//                         //   ),
//                         // ),
//                       ],
//                     ),
//                   ],
//                 ),
//
//                 const SizedBox(height: 16),
//
//                 // Footer: Last Received
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Row(
//                       children: [
//                         Icon(Icons.sync, size: 20, color: Colors.grey.shade500),
//                         const SizedBox(width: 6),
//                         Column(
//                           children: [
//                             Text('Received: ${dateTime['time']}'),
//                             Text(
//                               '${dateTime['date']}', // your dynamic part
//                               style: const TextStyle(
//                                 fontWeight: FontWeight.bold,
//                                 color: Colors.black87,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 12,
//                         vertical: 6,
//                       ),
//                       decoration: BoxDecoration(
//                         color: primaryColor.withOpacity(0.1),
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       child: Row(
//                         children: [
//                           Text(
//                             'Details',
//                             style: TextStyle(
//                               fontSize: 13,
//                               fontWeight: FontWeight.w500,
//                               color: primaryColor,
//                             ),
//                           ),
//                           const SizedBox(width: 4),
//                           Icon(
//                             Icons.arrow_forward_ios,
//                             size: 12,
//                             color: primaryColor,
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class HealthStatus {
//   final String label;
//   final IconData icon;
//   final Color color;
//
//   HealthStatus(this.label, this.icon, this.color);
// }
//
// HealthStatus getHealthStatus(String status) {
//   switch (status.toLowerCase()) {
//     case 'optimal':
//     case 'strong':
//       return HealthStatus('Optimal', Icons.check_circle, Colors.green);
//
//     case 'good':
//       return HealthStatus('Good', Icons.info, Colors.blue);
//
//     case 'fair':
//       return HealthStatus('Fair', Icons.warning, Colors.orange);
//
//     case 'poor':
//     case 'weak':
//       return HealthStatus('Poor', Icons.error, Colors.red);
//
//     default:
//       return HealthStatus('Unknown', Icons.help_outline, Colors.grey);
//   }
// }
//
// class SignalInfo {
//   final String label;
//   final Color color;
//   final String description;
//   final IconData icon;
//
//   SignalInfo({
//     required this.label,
//     required this.color,
//     required this.description,
//     required this.icon,
//   });
// }
//
// SignalInfo getSignalInfoFromString(String signalStatus) {
//   switch (signalStatus.toLowerCase()) {
//     case 'excellent':
//     case 'strong':
//       return SignalInfo(
//         label: 'Excellent',
//         color: Colors.green,
//         description: 'Strong and stable connection',
//         icon: Icons.signal_cellular_4_bar,
//       );
//
//     case 'good':
//       return SignalInfo(
//         label: 'Good',
//         color: Colors.greenAccent,
//         description: 'Reliable connection',
//         icon: Icons.signal_cellular_alt,
//       );
//
//     case 'fair':
//       return SignalInfo(
//         label: 'Fair',
//         color: Colors.orange,
//         description: 'Moderate connection',
//         icon: Icons.signal_cellular_alt_2_bar,
//       );
//
//     case 'poor':
//     case 'weak':
//       return SignalInfo(
//         label: 'Poor',
//         color: Colors.red,
//         description: 'Poor connection',
//         icon: Icons.signal_cellular_alt_1_bar,
//       );
//
//     case 'no signal':
//     case 'none':
//       return SignalInfo(
//         label: 'No Signal',
//         color: Colors.red,
//         description: 'No connection',
//         icon: Icons.signal_cellular_off,
//       );
//
//     default:
//       return SignalInfo(
//         label: 'Unknown',
//         color: Colors.grey,
//         description: 'Signal status unavailable',
//         icon: Icons.help_outline,
//       );
//   }
// }
//
// Widget buildSignalIconFromString(String signalStatus, {double size = 24}) {
//   final signalInfo = getSignalInfoFromString(signalStatus);
//
//   return Icon(signalInfo.icon, size: size, color: signalInfo.color);
// }
//
