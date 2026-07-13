import 'package:di_cqur/widget/quick_controll_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../db/db_model/device_status_model.dart';
import '../cubits/controls/controls_cubit.dart';
import '../cubits/device_status/device_status_cubit.dart';
import '../utils/country_code_clener.dart';
import '../widget/helth_status/matric_ui.dart';
import '../widget/overlay_transparent.dart';

class HealthDetails extends StatefulWidget {
  final DeviceStatus device;
  final String noOfZones;
  final String siteName;
  final String phoneNo;
  int userId;

  HealthDetails({
    super.key,
    required this.noOfZones,
    required this.siteName,
    required this.device,
    required this.phoneNo,
    this.userId = 0,
  });

  @override
  State<HealthDetails> createState() => _HealthDetailsState();
}

class _HealthDetailsState extends State<HealthDetails> {
  bool receiving = false;
  int get zoneCount => int.tryParse(widget.noOfZones) ?? 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Text(widget.siteName, overflow: TextOverflow.ellipsis),
        centerTitle: true,
      ),
      body: BlocConsumer<DeviceStatusCubit, DeviceStatusState>(
        listener: (context, state) {
          if (state is DeviceStatusLoaded) {
            setState(() => receiving = false);
          }
        },
        builder: (context, state) {
          /// Get latest device data if available
          // DeviceStatus device = widget.device;
          //
          // if (state is DeviceStatusLoaded) {
          //   final statusMap = {
          //     for (var s in state.list) cleanPhoneNumber(s.phoneNo): s,
          //   };
          //
          //   final updated = statusMap[cleanPhoneNumber(widget.phoneNo)];
          //
          //   if (updated != null) {
          //     device = updated;
          //   }
          // }
          DeviceStatus? device;

          if (state is DeviceStatusLoaded) {
            final cleanedPhone = cleanPhoneNumber(widget.phoneNo);

            /// Step 1: filter matching records
            final matches = state.list
                .where((s) => cleanPhoneNumber(s.phoneNo) == cleanedPhone)
                .toList();

            ///  Debug
            print("Matched count: ${matches.length}");

            for (var m in matches) {
              print("Status: ${m.systemStatus} | Time: ${m.receivedAt}");
            }

            /// Step 2: sort latest first
            matches.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

            /// Step 3: pick latest safely
            if (matches.isNotEmpty) {
              device = matches.first;
              print(" Latest picked: ${device.systemStatus}");
            } else {
              print(" No match found");
            }
          }

          /// fallback
          device ??= widget.device;
          final system = getSystemUI(device.systemStatus);
          final signal = getSignalUI(device.signal);
          final battery = getBatteryUI(device.battery);
          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ///  Quick Control
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cs.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: receiving
                              ? null
                              : () {
                                  setState(() => receiving = true);

                                  context.read<ControlCubit>().healthCheck(
                                    widget.phoneNo,
                                    widget.userId,
                                  );
                                },
                          icon: receiving
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.health_and_safety),
                          label: Text(
                            receiving ? "Fetching..." : "Get Health Status",
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    /// Header
                    Text(
                      'Health Details',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Real-time system status and power information',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// Metrics Grid (UPDATED DATA)
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 2.2,
                      children: [
                        metric(
                          context: context,
                          icon: Icons.power,
                          title: 'Main Power',
                          value: powerStatus(device.mainsPower),
                          color: Colors.orange,
                        ),

                        metric(
                          context: context,
                          icon: Icons.solar_power,
                          title: 'Solar Power',
                          value: powerStatus(device.solarPower),
                          color: Colors.yellow,
                        ),
                        metric(
                          context: context,
                          icon: system.icon,
                          title: 'System',
                          value: system.value,
                          color: system.color,
                        ),
                        metric(
                          context: context,
                          icon: signal.icon,
                          title: 'Signal',
                          value: signal.value,
                          color: signal.color,
                        ),
                        metric(
                          context: context,
                          icon: battery.icon,
                          title: 'Battery',
                          value: battery.value,
                          color: battery.color,
                        ),
                        if(zoneCount >8)
                       ... [metric(
                          context: context,
                          icon: Icons.alarm,
                          title: 'Wired Alarm',
                          value: device.wiredAlarm,
                          color: Colors.purple,
                        ),
                        metric(
                          context: context,
                          icon: Icons.add_alarm_rounded,
                          title: 'RF Alarm',
                          value: device.rfAlarm,
                          color: Colors.green,
                        ),
                        metric(
                          context: context,
                          icon: Icons.alarm,
                          title: 'EXT Alarm',
                          value: device.extAlarm,
                          color: Colors.blue,
                        ),]
                      ],
                    ),
                  ],
                ),
              ),

              /// 🔹 Overlay Loader
              if (receiving) const StatusOverlay(text: 'Receiving Status...'),
            ],
          );
        },
      ),
    );
  }

  // import 'package:di_cqur/widget/quick_controll_button.dart';
  // import 'package:flutter/material.dart';
  // import 'package:flutter_bloc/flutter_bloc.dart';
  // import '../../db/db_model/device_status_mosel.dart';
  // import '../cubits/controls/controls_cubit.dart';
  // import '../widget/overlay_transparent.dart';
  //
  // class HealthDetails extends StatefulWidget {
  //   final DeviceStatus device;
  //   final String phoneNo;
  //   int user_id;
  //
  //   HealthDetails({
  //     super.key,
  //     required this.device,
  //     required this.phoneNo,
  //     this.user_id = 0,
  //   });
  //
  //   @override
  //   State<HealthDetails> createState() => _HealthDetailsState();
  // }
  //
  // class _HealthDetailsState extends State<HealthDetails> {
  //   bool receiving = false;
  //
  //   @override
  //   Widget build(BuildContext context) {
  //     final theme = Theme.of(context);
  //     final cs = theme.colorScheme;
  //
  //     return Scaffold(
  //       backgroundColor: cs.surface,
  //       appBar: AppBar(title: const Text('Health Details'), centerTitle: true),
  //       body: Stack(
  //         children: [
  //           SingleChildScrollView(
  //             padding: const EdgeInsets.all(12),
  //             child: Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 /// 🔹 Quick Control
  //                 Container(
  //                   padding: const EdgeInsets.all(16),
  //                   decoration: BoxDecoration(
  //                     color: cs.primary.withOpacity(0.08),
  //                     borderRadius: BorderRadius.circular(16),
  //                   ),
  //                   child: Column(
  //                     crossAxisAlignment: CrossAxisAlignment.start,
  //                     children: [
  //                       ElevatedButton.icon(
  //                         onPressed: () {
  //                           context.read<ControlCubit>().healthCheck(
  //                             widget.phoneNo,
  //                             widget.user_id,
  //                           );
  //                         },
  //                         icon: const Icon(
  //                           Icons.health_and_safety,
  //                         ), // choose any icon
  //                         label: const Text("Get Health Status"),
  //                       ),
  //                       // Row(
  //                       //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //                       //   children: [
  //                       //     Text(
  //                       //       'Quick Control',
  //                       //       style: theme.textTheme.titleMedium?.copyWith(
  //                       //         fontWeight: FontWeight.bold,
  //                       //         color: cs.primary,
  //                       //       ),
  //                       //     ),
  //                       //     Container(
  //                       //       padding: const EdgeInsets.symmetric(
  //                       //         horizontal: 12,
  //                       //         vertical: 6,
  //                       //       ),
  //                       //       decoration: BoxDecoration(
  //                       //         color: cs.primary,
  //                       //         borderRadius: BorderRadius.circular(20),
  //                       //       ),
  //                       //       child: Text(
  //                       //         'SYNC',
  //                       //         style: theme.textTheme.labelSmall?.copyWith(
  //                       //           color: cs.onPrimary,
  //                       //           fontWeight: FontWeight.w600,
  //                       //         ),
  //                       //       ),
  //                       //     ),
  //                       //   ],
  //                       // ),
  //                       //       const SizedBox(height: 12),
  //                       //       QuickControlButton(
  //                       //         onPressed: () async {
  //                       //           context.read<ControlCubit>().healthCheck(
  //                       //             widget.phoneNo,
  //                       //             widget.user_id,
  //                       //           );
  //                       //         },
  //                       //       ),
  //                     ],
  //                   ),
  //                 ),
  //
  //                 const SizedBox(height: 20),
  //
  //                 /// 🔹 Header
  //                 Text(
  //                   'Health Details',
  //                   style: theme.textTheme.titleLarge?.copyWith(
  //                     fontWeight: FontWeight.bold,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 8),
  //                 Text(
  //                   'Real-time system status and power information',
  //                   style: theme.textTheme.bodyMedium?.copyWith(
  //                     color: cs.onSurfaceVariant,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 16),
  //
  //                 /// 🔹 Metrics Grid
  //                 GridView.count(
  //                   shrinkWrap: true,
  //                   physics: const NeverScrollableScrollPhysics(),
  //                   crossAxisCount: 2,
  //                   crossAxisSpacing: 12,
  //                   mainAxisSpacing: 12,
  //                   childAspectRatio: 1.4,
  //                   children: [
  //                     _metric(
  //                       icon: Icons.power,
  //                       title: 'Main Power',
  //                       value: widget.device.mainsPower,
  //                       color: Colors.orange,
  //                     ),
  //                     _metric(
  //                       icon: Icons.solar_power,
  //                       title: 'Solar Power',
  //                       value: widget.device.solarPower,
  //                       color: Colors.yellow,
  //                     ),
  //                     _metric(
  //                       icon: Icons.alarm,
  //                       title: 'System',
  //                       value: widget.device.systemStatus,
  //                       color: Colors.green,
  //                     ),
  //                     _metric(
  //                       icon: Icons.signal_cellular_alt,
  //                       title: 'Signal',
  //                       value: widget.device.signal,
  //                       color: Colors.blue,
  //                     ),
  //                     _metric(
  //                       icon: Icons.battery_charging_full,
  //                       title: 'Battery',
  //                       value: widget.device.battery,
  //                       color: Colors.green,
  //                     ),
  //                     _metric(
  //                       icon: Icons.alarm,
  //                       title: 'Wired Alarm',
  //                       value: widget.device.wiredAlarm,
  //                       color: Colors.purple,
  //                     ),
  //                     _metric(
  //                       icon: Icons.add_alarm_rounded,
  //                       title: 'RF Alarm',
  //                       value: widget.device.rfAlarm,
  //                       color: Colors.green,
  //                     ),
  //                     _metric(
  //                       icon: Icons.alarm,
  //                       title: 'EXT Alarm',
  //                       value: widget.device.extAlarm,
  //                       color: Colors.blue,
  //                     ),
  //                   ],
  //                 ),
  //               ],
  //             ),
  //           ),
  //
  //           if (receiving) const StatusOverlay(text: 'Receiving Status...'),
  //         ],
  //       ),
  //     );
  //   }



  // Widget _metric({
  //   required IconData icon,
  //   required String title,
  //   required String value,
  //   required Color color,
  // }) {
  //   final cs = Theme.of(context).colorScheme;
  //
  //   final bool offline = value.trim().isEmpty;
  //
  //   return Container(
  //     padding: const EdgeInsets.all(12),
  //     decoration: BoxDecoration(
  //       color: cs.surfaceContainerHighest,
  //       borderRadius: BorderRadius.circular(16),
  //       border: Border.all(color: cs.outlineVariant),
  //     ),
  //     child: Row(
  //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //       children: [
  //         /// Icon
  //         Container(
  //           padding: const EdgeInsets.all(8),
  //           decoration: BoxDecoration(
  //             color: color.withOpacity(0.15),
  //             borderRadius: BorderRadius.circular(12),
  //           ),
  //           child: Icon(icon, color: color, size: 20),
  //         ),
  //
  //         /// Content
  //         Expanded(
  //           child: Padding(
  //             padding: const EdgeInsets.symmetric(horizontal: 8),
  //             child: Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 /// Title
  //                 Text(
  //                   title,
  //                   style: Theme.of(context).textTheme.bodyMedium?.copyWith(
  //                     color: cs.onSurfaceVariant,
  //                   ),
  //                 ),
  //
  //                 const SizedBox(height: 4),
  //
  //                 /// Value
  //                 Text(
  //                   offline ? "Not Available" : value,
  //                   style: Theme.of(context).textTheme.titleMedium?.copyWith(
  //                     fontWeight: FontWeight.bold,
  //                     color: offline ? Colors.grey : null,
  //                   ),
  //                 ),
  //
  //                 const SizedBox(height: 4),
  //
  //                 /// Status Indicator
  //                 Row(
  //                   children: [
  //                     Icon(
  //                       offline ? Icons.cloud_off : Icons.check_circle,
  //                       color: offline ? Colors.grey : Colors.green,
  //                       size: 12,
  //                     ),
  //                     const SizedBox(width: 4),
  //                     Text(
  //                       offline ? "Offline" : "Live",
  //                       style: TextStyle(
  //                         fontSize: 10,
  //                         color:
  //                         offline ? Colors.grey : Colors.green,
  //                       ),
  //                     ),
  //                   ],
  //                 ),
  //               ],
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }
  // Widget _metric({
  //   required IconData icon,
  //   required String title,
  //   required String value,
  //   required Color color,
  // }) {
  //   final cs = Theme.of(context).colorScheme;
  //   final bool offline = value.isEmpty;
  //   //final bool offline = value == 'Not Updated';
  //   print("Value in health${value}");
  //   return Container(
  //     padding: const EdgeInsets.all(12),
  //     decoration: BoxDecoration(
  //       color: cs.surfaceContainerHighest,
  //       borderRadius: BorderRadius.circular(16),
  //       border: Border.all(color: cs.outlineVariant),
  //     ),
  //     child: Column(
  //       // crossAxisAlignment: CrossAxisAlignment.start,
  //       // mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //       children: [
  //         Row(
  //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //           children: [
  //             Container(
  //               padding: const EdgeInsets.all(8),
  //               decoration: BoxDecoration(
  //                 color: color.withOpacity(0.15),
  //                 borderRadius: BorderRadius.circular(12),
  //               ),
  //               child: Icon(icon, color: color, size: 20),
  //             ),
  //             //const SizedBox(height: 12),
  //             Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 Text(
  //                   title,
  //                   style: Theme.of(
  //                     context,
  //                   ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
  //                 ),
  //                 const SizedBox(height: 4),
  //                 Text(
  //                   value,
  //                   style: Theme.of(
  //                     context,
  //                   ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
  //                 ),
  //               ],
  //             ),
  //
  //             //     const Spacer(),
  //             //     Container(
  //             //       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  //             //       decoration: BoxDecoration(
  //             //         color: offline ? cs.errorContainer : cs.primaryContainer,
  //             //         borderRadius: BorderRadius.circular(12),
  //             //       ),
  //             //       child: Text(
  //             //         offline ? 'Offline' : 'Online',
  //             //         style: TextStyle(
  //             //           fontSize: 10,
  //             //           fontWeight: FontWeight.w600,
  //             //           color: offline
  //             //               ? cs.onErrorContainer
  //             //               : cs.onPrimaryContainer,
  //             //         ),
  //             //       ),
  //             //     ),
  //           ],
  //         ),
  //         // const SizedBox(height: 12),
  //         // Text(
  //         //   title,
  //         //   style: Theme.of(
  //         //     context,
  //         //   ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
  //         // ),
  //         // const SizedBox(height: 4),
  //         // Text(
  //         //   value,
  //         //   style: Theme.of(
  //         //     context,
  //         //   ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
  //         // ),
  //       ],
  //     ),
  //   );
  // }
}

// import 'package:another_telephony/telephony.dart';
// import 'package:di_cqur/widget/quick_controll_button.dart';
// import 'package:di_cqur/widget/zone_details_in_health.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import '../../db/db_model/device_status_mosel.dart';
// import '../cubits/device_status/device_status_cubit.dart';
// import '../db/db_helper/helper.dart';
// import '../widget/overlay_transparent.dart';
//
// class HealthDetails extends StatefulWidget {
//   final String phoneNo; // device number
//
//   const HealthDetails({super.key, required this.phoneNo});
//
//   @override
//   State<HealthDetails> createState() => _HealthDetailsState();
// }
//
// class _HealthDetailsState extends State<HealthDetails> {
//   final Telephony _telephony = Telephony.instance;
//   String? _responseMessage;
//   bool receiving = false;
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
//   // void _startListeningSms() async {
//   //   final hasPermission = await _hasPermission();
//   //
//   //   if (!hasPermission) {
//   //     return;
//   //   }
//   //   _telephony.listenIncomingSms(
//   //     onNewMessage: (SmsMessage message) {
//   //       final deviceStatus = parseSmsResponse(widget.phoneNo, message.body!);
//   //       context.read<DeviceStatusCubit>().saveStatus(deviceStatus);
//   //       setState(() {
//   //         _responseMessage = message.body;
//   //         receiving = false;
//   //       });
//   //     },
//   //     listenInBackground: false,
//   //   );
//   // }
//   void _startListeningSms() async {
//     debugPrint('[SMS] Checking SMS permission...');
//     final hasPermission = await _hasPermission();
//
//     if (!hasPermission) {
//       debugPrint('[SMS] Permission NOT granted. Listener stopped.');
//       return;
//     }
//
//     debugPrint('[SMS] Permission granted. Starting SMS listener...');
//
//     _telephony.listenIncomingSms(
//       onNewMessage: (SmsMessage message) {
//         debugPrint('[SMS] New SMS received');
//         debugPrint('[SMS] From: ${message.address}');
//         debugPrint('[SMS] Body: ${message.body}');
//
//         if (message.body == null) {
//           debugPrint('[SMS] SMS body is null. Ignoring message.');
//           return;
//         }
//
//         debugPrint('[SMS] Parsing SMS response...');
//         final deviceStatus =
//         parseSmsResponse(widget.phoneNo, message.body!);
//
//         debugPrint('[SMS] Parsed Device Status: $deviceStatus');
//
//         context.read<DeviceStatusCubit>().saveStatus(deviceStatus);
//         debugPrint('[SMS] Device status saved to Cubit');
//
//         setState(() {
//           _responseMessage = message.body;
//           receiving = false;
//         });
//
//         debugPrint('[SMS] UI updated successfully');
//       },
//       listenInBackground: false,
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: AppBar(title: const Text('Health Details'), centerTitle: true),
//       body: Stack(
//         children: [
//           SingleChildScrollView(
//             padding: const EdgeInsets.all(12),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Quick Control Section
//                 Container(
//                   padding: const EdgeInsets.all(16),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFF2979FF).withOpacity(0.08),
//                     borderRadius: BorderRadius.circular(16),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           const Text(
//                             'Quick Control',
//                             style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.bold,
//                               color: Color(0xFF2979FF),
//                             ),
//                           ),
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 12,
//                               vertical: 6,
//                             ),
//                             decoration: BoxDecoration(
//                               color: const Color(0xFF2979FF),
//                               borderRadius: BorderRadius.circular(20),
//                             ),
//                             child: const Text(
//                               'SYNC',
//                               style: TextStyle(
//                                 color: Colors.white,
//                                 fontSize: 12,
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 12),
//                       QuickControlButton(
//                         onPressed: () async {
//                           debugPrint('[BTN] Send STATUS button pressed');
//
//                           try {
//
//                             final message = "STATUS";
//                             debugPrint('[SMS] Preparing to send SMS');
//                             debugPrint('[SMS] To: ${widget.phoneNo}');
//                             debugPrint('[SMS] Message: $message');
//
//                             await _telephony.sendSms(
//                               to: widget.phoneNo,
//                               message: message,
//                             );
//
//                             debugPrint('[SMS] SMS sent successfully');
//
//                             setState(() {
//                               receiving = true;
//                             });
//                             debugPrint('[UI] receiving = true');
//
//                             debugPrint('[SMS] Starting listener for incoming response');
//                             _startListeningSms();
//                           } catch (e, stack) {
//                             debugPrint('[ERROR] Failed to send SMS');
//                             debugPrint('[ERROR] $e');
//                             debugPrintStack(stackTrace: stack);
//
//                             setState(() {
//                               receiving = false;
//                             });
//                           }
//                         },
//
//
//                       ),
//                     ],
//                   ),
//                 ),
//
//                 const SizedBox(height: 20),
//
//                 // Health Details Header
//                 Text(
//                   'Health Details',
//                   style: TextStyle(
//                     fontSize: 20,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.grey[800],
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   'Real-time system status and power information',
//                   style: TextStyle(fontSize: 14, color: Colors.grey[600]),
//                 ),
//                 const SizedBox(height: 16),
//
//                 // Health Metrics Grid (via Cubit)
//                 BlocBuilder<DeviceStatusCubit, DeviceStatusState>(
//                   builder: (context, state) {
//                     if (state is DeviceStatusLoaded && state.list.isNotEmpty) {
//                       final device = state.list.last;
//                       return GridView.count(
//                         shrinkWrap: true,
//                         physics: const NeverScrollableScrollPhysics(),
//                         crossAxisCount: 2,
//                         crossAxisSpacing: 12,
//                         mainAxisSpacing: 12,
//                         childAspectRatio: 1.4,
//                         children: [
//                           _buildMetricCard(
//                             icon: Icons.power,
//                             title: 'Main Power',
//                             value: device.mainsPower,
//                             color: Colors.orange,
//                           ),
//                           _buildMetricCard(
//                             icon: Icons.solar_power,
//                             title: 'Solar Power',
//                             value: device.solarPower,
//                             color: Colors.yellow[700]!,
//                           ),
//                           _buildMetricCard(
//                             icon: Icons.alarm,
//                             title: 'System',
//                             value: device.systemStatus,
//                             color: Colors.green,
//                           ),
//                           _buildMetricCard(
//                             icon: Icons.signal_cellular_alt,
//                             title: 'Signal',
//                             value: device.signal,
//                             color: Colors.blue,
//                           ),
//                           _buildMetricCard(
//                             icon: Icons.battery_charging_full,
//                             title: 'Battery',
//                             value: device.battery,
//                             color: Colors.green,
//                           ),
//                           _buildMetricCard(
//                             icon: Icons.alarm,
//                             title: 'Wired Alarm',
//                             value: device.wiredAlarm,
//                             color: Colors.purple,
//                           ),
//                           _buildMetricCard(
//                             icon: Icons.add_alarm_rounded,
//                             title: 'RF Alarm',
//                             value: device.rfAlarm,
//                             color: Colors.green,
//                           ),
//                           _buildMetricCard(
//                             icon: Icons.alarm,
//                             title: 'EXT Alarm',
//                             value: device.extAlarm,
//                             color: Colors.blue,
//                           ),
//                         ],
//                       );
//                     }
//                     return const Center(
//                       child: Text("Waiting for device status..."),
//                     );
//                   },
//                 ),
//               ],
//             ),
//           ),
//           if(receiving)
//           StatusOverlay(text: 'Receiving Status...'),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildMetricCard({
//     required IconData icon,
//     required String title,
//     required String value,
//     required Color color,
//   }) {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: Colors.grey[200]!),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.03),
//             blurRadius: 8,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       padding: const EdgeInsets.all(12),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: color.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: Icon(icon, color: color, size: 20),
//               ),
//               const Spacer(),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: value == 'Not Updated'
//                       ? Colors.red[50]
//                       : Colors.green[50],
//                   borderRadius: BorderRadius.circular(12),
//                   border: Border.all(
//                     color: value == 'Not Updated'
//                         ? Colors.red[100]!
//                         : Colors.green[100]!,
//                   ),
//                 ),
//                 child: Text(
//                   value == 'Not Updated' ? 'Offline' : 'Online',
//                   style: TextStyle(
//                     color: value == 'Not Updated'
//                         ? Colors.red[400]
//                         : Colors.green[400],
//                     fontSize: 10,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Text(title, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
//           const SizedBox(height: 4),
//           Text(
//             value,
//             style: TextStyle(
//               fontSize: 16,
//               fontWeight: FontWeight.bold,
//               color: Colors.grey[800],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
