import 'dart:ui';
import 'package:di_cqur/service/zone_loader_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/app_prefs.dart';
import '../cubits/controls/controls_cubit.dart';
import '../db/db_model/settings_model/zone_status_check.dart';
import '../repository/site_repo.dart';
import '../repository/zone_lable_repo.dart';
import '../repository/zone_status_repo.dart';
import '../shared_preference/control_status_prefs.dart';
import '../widget/switch_row_tile.dart';

class ControlScreen extends StatefulWidget {
  final String phoneNo;
  final String deviceName;

  const ControlScreen({
    super.key,
    required this.phoneNo,
    required this.deviceName,
  });
  @override
  State<ControlScreen> createState() => _ControlScreenState();

}
class _ControlScreenState extends State<ControlScreen> {
  String? controlStatus;
  String _selectedButton = '';
  bool isHooterOn = true;
  bool isZoneOn = true;
  bool isArmed = false;
  List<ZoneSetting> zones = [];
  @override
  void initState() {
    final cubit = context.read<ControlCubit>();
    cubit.loadStatus(); // load once here
    //loadAlarmFlag();
   // loadZones();
    super.initState();
  }

  // Future<void> loadZones() async {
  //   final result = await ZoneLoaderService.loadZones(widget.phoneNo);
  //
  //   setState(() {
  //     zones = result;
  //   });
  // }

  // Future<void> loadAlarmFlag() async {
  //  // final value = await AppPrefs.getAlarmFlag();
  //
  //   setState(() {
  //     isHooterOn = value;
  //   });
  // }

  Widget _glassButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
    bool isDark,
    bool isSelected,
  ) {
    bool isPressed = _selectedButton == label;

    return GestureDetector(
      onTapDown: (_) => setState(() => _selectedButton = label),
      onTapUp: (_) => Future.delayed(
        const Duration(milliseconds: 400),
        () => setState(() => _selectedButton = ''),
      ),
      onTapCancel: () => setState(() => _selectedButton = ''),
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 150),
        scale: isPressed ? 0.95 : 1.0,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: isPressed ? 0.85 : 1.0,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withOpacity(0.9)
                      : isDark
                      ? Colors.white.withOpacity(0.08)
                      : Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.35),
                      blurRadius: 18,
                      offset: const Offset(4, 8),
                    ),
                    BoxShadow(
                      color: Colors.white.withOpacity(0.15),
                      blurRadius: 6,
                      spreadRadius: 2,
                      offset: const Offset(2, 4),
                    ),
                    isDark
                        ? const BoxShadow(
                            color: Colors.black26,
                            blurRadius: 25,
                            offset: Offset(0, 10),
                          )
                        : BoxShadow(
                            color: Colors.white.withOpacity(0.6),
                            blurRadius: 10,
                            offset: const Offset(-4, -4),
                          ),
                  ],
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 38,
                        color: isSelected ? Colors.white : color,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white : Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openZoneSettings() async {
    final result = await showZoneSettingBottomSheet(
      context: context,
      zones: zones,
    );

    if (result != null) {
      for (var zone in result) {
        await ZoneStatusRepository().insertZone(zone);
      }

      setState(() {
        zones = result;
      });
    }
  }

  Widget _statusCard(ControlState state, bool isDark, ColorScheme colors) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withOpacity(0.15)
                : Colors.white.withOpacity(0.9),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.3)
                  : Colors.black.withOpacity(0.1),
              width: 0.2,
            ),
          ),
          child: Column(
            children: [
              Text(
                widget.deviceName.toUpperCase(),
                style: TextStyle(
                  color: isDark ? Colors.white70 : colors.onBackground,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ControlCubit, ControlState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          });
        }
      },
      builder: (context, state) {
        final cubit = context.read<ControlCubit>();
        final colors = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        final buttonColors = {'Panic': Colors.red, 'Reset': colors.primary};

        final icons = {
          'Panic': Icons.warning_amber_rounded,
          'Reset': Icons.restart_alt,
        };

        final actions = {
          'Panic': () => cubit.panic(widget.phoneNo),
          'Reset': () => cubit.reset(widget.phoneNo),
        };

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: Text("Control Panel"),
            // backgroundColor: Colors.transparent,
            elevation: 0,
            // actions: [
            //   IconButton(
            //     icon: const Icon(Icons.settings),
            //     onPressed: () async {
            //       await openZoneSettings();
            //     },
            //   ),
            // ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [
                        colors.primaryContainer.withOpacity(0.6),
                        colors.background,
                      ]
                    : [const Color(0xFFE3F2FD), Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),

            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 100, 16, 16),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _statusCard(state, isDark, colors)),

                  const SliverToBoxAdapter(child: SizedBox(height: 20)),

                  /// BUTTON GRID
                  SliverGrid(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final label = buttonColors.keys.elementAt(index);
                      return _glassButton(
                        context,
                        label,
                        icons[label]!,
                        buttonColors[label]!,
                        actions[label]!,
                        isDark,
                        _selectedButton == label,
                      );
                    }, childCount: buttonColors.length),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 18,
                        ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),

                  /// SWITCH SECTION
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchRowTile(
                          title: 'ARM / DISARM',
                          subtitle: state.isArmed
                              ? 'System Armed'
                              : 'System Disarmed',
                          icon: Icons.security,
                          value: state.isArmed,
                          onChanged: (val) async {
                            //setState(() => state.isArmed  = val);

                            // final cubit = context.read<ControlCubit>();

                            if (val) {
                              //  ARM
                              context.read<ControlCubit>().arm(widget.phoneNo);
                            } else {
                              // DISARM
                              cubit.disarm(widget.phoneNo);
                            }
                          },
                          showBackground: true,
                        ),
                        SwitchRowTile(
                          title: 'Hooter Control',
                          subtitle: state.isHooterOn
                              ? 'Hooter ON'
                              : 'Hooter OFF',
                          icon: state.isHooterOn
                              ? Icons.volume_up
                              : Icons.volume_off,
                          value: state.isHooterOn,
                          onChanged: (val) async {
                            //  setState(() => isHooterOn = val);

                            // final cubit = context.read<ControlCubit>();

                            //  Keep your original API
                            context.read<ControlCubit>().hooterOnOff(
                              widget.phoneNo,
                              val,
                            );

                          //   await AppPrefs.setAlarmFlag(val);
                          },
                          showBackground: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // import 'dart:ui';
  // import 'package:di_cqur/service/zone_loader_service.dart';
  // import 'package:flutter/material.dart';
  // import 'package:flutter_bloc/flutter_bloc.dart';
  //
  // import '../core/app_prefs.dart';
  // import '../cubits/controls/controls_cubit.dart';
  // import '../db/db_model/settings_model/zone_status_check.dart';
  // import '../repository/site_repo.dart';
  // import '../repository/zone_lable_repo.dart';
  // import '../repository/zone_status_repo.dart';
  // import '../shared_preference/control_status_prefs.dart';
  // import '../widget/switch_row_tile.dart';
  // class ControlScreen extends StatefulWidget {
  //   final String phoneNo;
  //   final String deviceName;
  //
  //   const ControlScreen({super.key, required this.phoneNo , required this.deviceName});
  //   @override
  //   State<ControlScreen> createState() => _ControlScreenState();
  // }
  //
  // class _ControlScreenState extends State<ControlScreen> {
  //   String? controlStatus;
  //   String _selectedButton = '';
  //   bool isHooterOn = true;
  //   bool isZoneOn = true;
  //   bool isArmed = false;
  //   List<ZoneSetting> zones = [];
  //   @override
  //   void initState() {
  //     final cubit = context.read<ControlCubit>();
  //     cubit.loadStatus(); // load once here
  //     loadAlarmFlag();
  //     loadZones();
  //     super.initState();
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
  //   Future<void> loadAlarmFlag() async {
  //     final value = await AppPrefs.getAlarmFlag();
  //
  //     setState(() {
  //       isHooterOn = value;
  //     });
  //   }
  //
  //   Widget _glassButton(
  //     BuildContext context,
  //     String label,
  //     IconData icon,
  //     Color color,
  //     VoidCallback onTap,
  //     bool isDark,
  //     bool isSelected,
  //   ) {
  //     bool isPressed = _selectedButton == label;
  //
  //     return GestureDetector(
  //       onTapDown: (_) => setState(() => _selectedButton = label),
  //       onTapUp: (_) => Future.delayed(
  //         const Duration(milliseconds: 400),
  //         () => setState(() => _selectedButton = ''),
  //       ),
  //       onTapCancel: () => setState(() => _selectedButton = ''),
  //       onTap: onTap,
  //       child: AnimatedScale(
  //         duration: const Duration(milliseconds: 150),
  //         scale: isPressed ? 0.95 : 1.0,
  //         child: AnimatedOpacity(
  //           duration: const Duration(milliseconds: 200),
  //           opacity: isPressed ? 0.85 : 1.0,
  //           child: ClipRRect(
  //             borderRadius: BorderRadius.circular(20),
  //             child: BackdropFilter(
  //               filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
  //               child: Container(
  //                 padding: const EdgeInsets.all(16),
  //                 decoration: BoxDecoration(
  //                   color: isSelected
  //                       ? color.withOpacity(0.9)
  //                       : isDark
  //                       ? Colors.white.withOpacity(0.08)
  //                       : Colors.white.withOpacity(0.9),
  //                   borderRadius: BorderRadius.circular(20),
  //                   boxShadow: [
  //                     BoxShadow(
  //                       color: Colors.black.withOpacity(0.35),
  //                       blurRadius: 18,
  //                       offset: const Offset(4, 8),
  //                     ),
  //                     BoxShadow(
  //                       color: Colors.white.withOpacity(0.15),
  //                       blurRadius: 6,
  //                       spreadRadius: 2,
  //                       offset: const Offset(2, 4),
  //                     ),
  //                     isDark
  //                         ? const BoxShadow(
  //                             color: Colors.black26,
  //                             blurRadius: 25,
  //                             offset: Offset(0, 10),
  //                           )
  //                         : BoxShadow(
  //                             color: Colors.white.withOpacity(0.6),
  //                             blurRadius: 10,
  //                             offset: const Offset(-4, -4),
  //                           ),
  //                   ],
  //                 ),
  //                 child: Center(
  //                   child: Column(
  //                     mainAxisSize: MainAxisSize.min,
  //                     children: [
  //                       Icon(
  //                         icon,
  //                         size: 38,
  //                         color: isSelected ? Colors.white : color,
  //                       ),
  //                       const SizedBox(height: 10),
  //                       Text(
  //                         label,
  //                         style: TextStyle(
  //                           fontSize: 16,
  //                           fontWeight: FontWeight.w600,
  //                           color: isSelected
  //                               ? Colors.white
  //                               : (isDark ? Colors.white : Colors.black87),
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                 ),
  //               ),
  //             ),
  //           ),
  //         ),
  //       ),
  //     );
  //   }
  //
  //   Future<void> openZoneSettings() async {
  //     final result = await showZoneSettingBottomSheet(
  //       context: context,
  //       zones: zones,
  //     );
  //
  //     if (result != null) {
  //       for (var zone in result) {
  //         await ZoneStatusRepository().insertZone(zone);
  //       }
  //
  //       setState(() {
  //         zones = result;
  //       });
  //     }
  //   }
  //
  //   Widget _statusCard(ControlState state, bool isDark, ColorScheme colors) {
  //     return ClipRRect(
  //       borderRadius: BorderRadius.circular(20),
  //       child: BackdropFilter(
  //         filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
  //         child: Container(
  //           padding: const EdgeInsets.all(20),
  //           decoration: BoxDecoration(
  //             color: isDark
  //                 ? Colors.white.withOpacity(0.15)
  //                 : Colors.white.withOpacity(0.9),
  //             border: Border.all(
  //               color: isDark
  //                   ? Colors.white.withOpacity(0.3)
  //                   : Colors.black.withOpacity(0.1),
  //               width: 0.2,
  //             ),
  //           ),
  //           child: Column(
  //             children: [
  //               Text(
  //                 widget.deviceName.toUpperCase(),
  //                 style: TextStyle(
  //                   color: isDark ? Colors.white70 : colors.onBackground,
  //                   fontWeight: FontWeight.bold,
  //                   fontSize: 18,
  //                 ),
  //               ),
  //               // Row(
  //               //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //               //   children: [
  //               //     Icon(Icons.lock_open, size: 40, color: state.statusColor),
  //               //     Column(
  //               //       crossAxisAlignment: CrossAxisAlignment.start,
  //               //       children: [
  //               //         Text(
  //               //           "SYSTEM STATUS",
  //               //           style: TextStyle(
  //               //             color: isDark ? Colors.white70 : colors.onBackground,
  //               //             fontWeight: FontWeight.bold,
  //               //             fontSize: 18,
  //               //           ),
  //               //         ),
  //               //
  //               //         Text(
  //               //           "${state.isLoading ? 'Loading...' : state.status}",
  //               //           style: TextStyle(
  //               //             color: state.statusColor,
  //               //             fontWeight: FontWeight.w600,
  //               //           ),
  //               //         ),
  //               //       ],
  //               //     ),
  //               //   ],
  //               // ),
  //             ],
  //           ),
  //         ),
  //       ),
  //     );
  //   }
  //
  //   @override
  //   Widget build(BuildContext context) {
  //     return BlocConsumer<ControlCubit, ControlState>(
  //       listener: (context, state) {
  //         if (state.errorMessage != null) {
  //           WidgetsBinding.instance.addPostFrameCallback((_) {
  //             ScaffoldMessenger.of(context).showSnackBar(
  //               SnackBar(
  //                 content: Text(state.errorMessage!),
  //                 backgroundColor: Colors.red,
  //                 behavior: SnackBarBehavior.floating,
  //               ),
  //             );
  //           });
  //         }
  //       },
  //       builder: (context, state) {
  //         final cubit = context.read<ControlCubit>();
  //         final colors = Theme.of(context).colorScheme;
  //         final isDark = Theme.of(context).brightness == Brightness.dark;
  //
  //         final buttonColors = {
  //           // 'Arm': Colors.green,
  //           // 'Disarm': Colors.blue,
  //           'Panic': Colors.red,
  //           'Reset': colors.primary,
  //         };
  //
  //         final icons = {
  //           // 'Arm': Icons.lock,
  //           // 'Disarm': Icons.lock_open,
  //           'Panic': Icons.warning_amber_rounded,
  //           'Reset': Icons.restart_alt,
  //         };
  //
  //         final actions = {
  //           // 'Arm': () => cubit.arm(widget.phoneNo),
  //           // 'Disarm': () => cubit.disarm(widget.phoneNo),
  //           'Panic': () => cubit.panic(widget.phoneNo),
  //           'Reset': () => cubit.reset(widget.phoneNo),
  //         };
  //
  //         return Scaffold(
  //           extendBodyBehindAppBar: true,
  //           appBar: AppBar(
  //             title: Text("Control Panel"),
  //             // backgroundColor: Colors.transparent,
  //             elevation: 0,
  //             actions: [
  //               IconButton(
  //                 icon: const Icon(Icons.settings),
  //                 onPressed: () async {
  //                   await openZoneSettings();
  //                   // final result = await showZoneSettingBottomSheet(
  //                   //   context: context,
  //                   //   zones: zones,
  //                   // );
  //
  //                   // if (result != null) {
  //                   //   for (final z in result) {
  //                   //     debugPrint('Zone ${z.index} (${z.name}) → ${z.enabled}');
  //                   //   }
  //                   // }
  //                 },
  //               ),
  //             ],
  //           ),
  //           body: Container(
  //             decoration: BoxDecoration(
  //               gradient: LinearGradient(
  //                 colors: isDark
  //                     ? [
  //                         colors.primaryContainer.withOpacity(0.6),
  //                         colors.background,
  //                       ]
  //                     : [const Color(0xFFE3F2FD), Colors.white],
  //                 begin: Alignment.topLeft,
  //                 end: Alignment.bottomRight,
  //               ),
  //             ),
  //             child: Padding(
  //               padding: const EdgeInsets.fromLTRB(16, 100, 16, 16),
  //               child: CustomScrollView(
  //                 slivers: [
  //                   SliverToBoxAdapter(child: _statusCard(state, isDark, colors)),
  //
  //                   const SliverToBoxAdapter(child: SizedBox(height: 20)),
  //
  //                   /// BUTTON GRID
  //                   SliverGrid(
  //                     delegate: SliverChildBuilderDelegate((context, index) {
  //                       final label = buttonColors.keys.elementAt(index);
  //                       return _glassButton(
  //                         context,
  //                         label,
  //                         icons[label]!,
  //                         buttonColors[label]!,
  //                         actions[label]!,
  //                         isDark,
  //                         _selectedButton == label,
  //                       );
  //                     }, childCount: buttonColors.length),
  //                     gridDelegate:
  //                         const SliverGridDelegateWithFixedCrossAxisCount(
  //                           crossAxisCount: 2,
  //                           mainAxisSpacing: 18,
  //                           crossAxisSpacing: 18,
  //                         ),
  //                   ),
  //
  //                   const SliverToBoxAdapter(child: SizedBox(height: 24)),
  //
  //                   /// SWITCH SECTION
  //                   SliverToBoxAdapter(
  //                     child: Column(
  //                       crossAxisAlignment: CrossAxisAlignment.start,
  //                       children: [
  //                         // Text(
  //                         //   'System Controls',
  //                         //   style: TextStyle(
  //                         //     fontSize: 18,
  //                         //     fontWeight: FontWeight.w600,
  //                         //   ),
  //                         // ),
  //                         // const SizedBox(height: 8),
  //                         // Text(
  //                         //   'Toggle system features and zones',
  //                         //   style: TextStyle(color: Colors.grey, fontSize: 13),
  //                         // ),
  //                         // const SizedBox(height: 16),
  //                         SwitchRowTile(
  //                           title: 'ARM / DISARM',
  //                           subtitle: isArmed ? 'System Armed' : 'System Disarmed',
  //                           icon: Icons.security,
  //                           value: isArmed,
  //                           onChanged: (val) async {
  //                             setState(() => isArmed = val);
  //
  //                             final cubit = context.read<ControlCubit>();
  //
  //                             if (val) {
  //                               //  ARM
  //                               cubit.arm(widget.phoneNo);
  //                             } else {
  //                               // DISARM
  //                               cubit.disarm(widget.phoneNo);
  //                             }
  //                           },
  //                           showBackground: true,
  //                         ),
  //                         SwitchRowTile(
  //                           title: 'Hooter Control',
  //                           subtitle: isHooterOn ? 'Hooter ON' : 'Hooter OFF',
  //                           icon: isHooterOn
  //                               ? Icons.volume_up
  //                               : Icons.volume_off,
  //                           value: isHooterOn,
  //                           onChanged: (val) async {
  //                             setState(() => isHooterOn = val);
  //
  //                             final cubit = context.read<ControlCubit>();
  //
  //                             // 🔥 Keep your original API
  //                             cubit.hooterOnOff(widget.phoneNo, val);
  //
  //                             await AppPrefs.setAlarmFlag(val);
  //                           },
  //                           showBackground: true,
  //                         ),
  //
  //                         // SwitchRowTile(
  //                         //   title: 'Zone Management',
  //                         //   subtitle: 'Toggle individual zones',
  //                         //   icon: Icons.location_city,
  //                         //   value: isZoneOn,
  //                         //   onChanged: (val) {
  //                         //     setState(() => isZoneOn = val);
  //                         //     cubit.reset(widget.phoneNo);
  //                         //
  //                         //   } ,
  //                         //   showBackground: true,
  //                         // ),
  //                         const SizedBox(height: 40),
  //                       ],
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //
  //               // Column(
  //               //   children: [
  //               //     // Status Card
  //               //     ClipRRect(
  //               //       borderRadius: BorderRadius.circular(20),
  //               //       child: BackdropFilter(
  //               //         filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
  //               //         child: Container(
  //               //           padding: const EdgeInsets.all(20),
  //               //           decoration: BoxDecoration(
  //               //             color: isDark
  //               //                 ? Colors.white.withOpacity(0.15)
  //               //                 : Colors.white.withOpacity(0.9),
  //               //             border: Border.all(
  //               //               color: isDark
  //               //                   ? Colors.white.withOpacity(0.3)
  //               //                   : Colors.black.withOpacity(0.1),
  //               //               width: 0.2,
  //               //             ),
  //               //           ),
  //               //           child: Row(
  //               //             mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //               //             children: [
  //               //               Icon(Icons.lock_open, size: 40, color: state.statusColor),
  //               //               Column(
  //               //                 crossAxisAlignment: CrossAxisAlignment.start,
  //               //                 children: [
  //               //                   Text(
  //               //                     "SYSTEM STATUS",
  //               //                     style: TextStyle(
  //               //                       color: isDark ? Colors.white70 : colors.onBackground,
  //               //                       fontWeight: FontWeight.bold,
  //               //                       fontSize: 18,
  //               //                     ),
  //               //                   ),
  //               //                   Text(
  //               //                     state.status,
  //               //                     style: TextStyle(
  //               //                       color: state.statusColor,
  //               //                       fontWeight: FontWeight.w600,
  //               //                     ),
  //               //                   ),
  //               //                 ],
  //               //               ),
  //               //             ],
  //               //           ),
  //               //         ),
  //               //       ),
  //               //     ),
  //               //     const SizedBox(height: 20),
  //               //
  //               //     // Button Grid
  //               //     Expanded(
  //               //       child: GridView.count(
  //               //         crossAxisCount: 2,
  //               //         mainAxisSpacing: 18,
  //               //         crossAxisSpacing: 18,
  //               //         children: buttonColors.keys.map((label) {
  //               //           return _glassButton(
  //               //             context,
  //               //             label,
  //               //             icons[label]!,
  //               //             buttonColors[label]!,
  //               //             actions[label]!,
  //               //             isDark,
  //               //             _selectedButton == label,
  //               //           );
  //               //         }).toList(),
  //               //       ),
  //               //     ),
  //               //     if (state.isLoading)
  //               //       const Padding(
  //               //         padding: EdgeInsets.all(12),
  //               //         child: CircularProgressIndicator(color: Colors.white),
  //               //       ),
  //               //     const SizedBox(height: 20),
  //               //     // Switch Controls Section
  //               //     Text(
  //               //       'System Controls',
  //               //       style: TextStyle(
  //               //         fontSize: 18,
  //               //         fontWeight: FontWeight.w600,
  //               //         color: Colors.grey.shade800,
  //               //       ),
  //               //     ),
  //               //     const SizedBox(height: 8),
  //               //     Text(
  //               //       'Toggle system features and zones',
  //               //       style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
  //               //     ),
  //               //
  //               //     const SizedBox(height: 16),
  //               //
  //               //     SwitchRowTile(
  //               //       title: 'Hooter Control',
  //               //       subtitle: 'Enable/disable alarm sound',
  //               //       icon: Icons.speaker_phone_sharp,
  //               //       value: isHooterOn,
  //               //       onChanged: (val) {
  //               //         setState(() => isHooterOn = val);
  //               //       },
  //               //       showBackground: true,
  //               //     ),
  //               //
  //               //     SwitchRowTile(
  //               //       title: 'Zone Management',
  //               //       subtitle: 'Toggle individual zones',
  //               //       icon: Icons.location_city,
  //               //       value: isZoneOn,
  //               //       onChanged: (val) {
  //               //         setState(() => isZoneOn = val);
  //               //       },
  //               //       showBackground: true,
  //               //     ),
  //               //   ],
  //               // ),
  //             ),
  //           ),
  //         );
  //       },
  //     );
  //   }

  Future<List<ZoneSetting>?> showZoneSettingBottomSheet({
    required BuildContext context,
    required List<ZoneSetting> zones,
  }) {
    // Create a mutable copy so original list is untouched
    final List<ZoneSetting> localZones = zones
        .map(
          (z) => ZoneSetting(
            index: z.index,
            name: z.name,
            enabled: z.enabled,
            simNumber: widget.phoneNo,
          ),
        )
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

        return SafeArea(
          top: false,
          child: StatefulBuilder(
            builder: (context, setState) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: colors.outline,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    Text('Zone Settings', style: theme.textTheme.titleLarge),

                    const SizedBox(height: 16),

                    // Zone list
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: localZones.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final zone = localZones[i];

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: colors.primary.withOpacity(0.1),
                              child: Text(
                                zone.index.toString(),
                                style: TextStyle(color: colors.primary),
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

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context, localZones),
                            child: const Text('Save'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
