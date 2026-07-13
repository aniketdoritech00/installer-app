import 'package:di_cqur/repository/sim_details_repo.dart';
import 'package:di_cqur/service/install_source_service.dart';
import 'package:di_cqur/views/splash.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:flutter_sim_data/sim_data.dart';
import 'package:flutter_sim_data/sim_data_model.dart';
import 'package:permission_handler/permission_handler.dart';

import 'cubits/sim_detail/sim_detail_cubit.dart';
import 'db/db_model/sim_detail_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Telephony Demo',
      home: PermissionGate(),
    );
  }
}

class PermissionGate extends StatefulWidget {
  const PermissionGate({super.key});

  @override
  State<PermissionGate> createState() => _PermissionGateState();
}

class _PermissionGateState extends State<PermissionGate>
    with WidgetsBindingObserver {
  bool _isNavigated = false;
  bool _isCheckingPermissions = false; // NEW: prevents concurrent runs
  bool _isDialogShowing = false; // NEW: prevents duplicate dialogs
  final SimDetailRepository repository = SimDetailRepository();
  final List<Permission> _permissions = [
    Permission.sms,
    Permission.phone,
    Permission.notification,
    Permission.systemAlertWindow,
    Permission.ignoreBatteryOptimizations
  ];

  // Cached once per app launch — install source can't change at runtime.
  bool? _isSideloaded;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _handlePermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_isNavigated &&
        !_isDialogShowing) {
      _handlePermissions();
    }
  }

  Future<bool> _isLikelySideloaded() async {
    if (_isSideloaded != null) return _isSideloaded!;
    final isPlayStore = await InstallSourceService.isInstalledFromPlayStore();
    // If the check fails (null), fall back to treating it as sideloaded —
    // safer to show the restricted-settings dialog unnecessarily than to
    // silently fail to fix a real block.
    _isSideloaded = isPlayStore != true;
    return _isSideloaded!;
  }

  bool _isSensitivePermission(Permission permission) {
    return permission == Permission.sms ||
        permission == Permission.systemAlertWindow ||
        permission == Permission.phone;
  }

  Future<void> _handlePermissions() async {
    if (_isNavigated || _isCheckingPermissions || _isDialogShowing) return;
    _isCheckingPermissions = true;

    try {
      final sideloaded = await _isLikelySideloaded();

      for (Permission permission in _permissions) {
        final status = await permission.status;

        if (!status.isGranted) {
          final result = await permission.request();

          if (!result.isGranted) {
            if (result.isPermanentlyDenied) {
              _showRestrictedSettingsDialog();
              return;
            }

            // Sideloaded install + denied on a Play-Protect-sensitive
            // permission => almost certainly the restricted-settings block,
            // not a genuine user "Deny" tap.
            if (result.isDenied &&
                sideloaded &&
                _isSensitivePermission(permission)) {
              _showRestrictedSettingsDialog();
              return;
            }

            return;
          }
        }
      }

      if (!await FlutterOverlayWindow.isPermissionGranted()) {
        await FlutterOverlayWindow.requestPermission();
      }

      final sims = await repository.getByUser(1);
      if (sims == null) {
        await _openSimSelection();
      } else {
        _navigateToSplash();
      }
    } finally {
      _isCheckingPermissions = false;
    }
  }

  Future<void> _openSimSelection() async {
    final simData = await SimData().getSimData();

    if (!mounted) return;

    if (simData.isEmpty) {
      _navigateToSplash();
      return;
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("Select Primary SIM"),
        content: SizedBox(
          width: double.maxFinite,
          child: SelectSimCard(
            simData: simData,
            onTap: (sim) {
              confirmSim(context, sim);
              Navigator.pop(context);
              _navigateToSplash();
            },
          ),
        ),
      ),
    );
  }

  void confirmSim(BuildContext context, SimDataModel sim) {
    final model = SimDetailModel(
      userId: 1,
      carrier: sim.carrierName,
      subscriptionId: sim.subscriptionId,
      number: sim.phoneNumber,
      slot: sim.simSlotIndex,
    );
    context.read<SimDetailCubit>().addSim(model);
  }

  void _navigateToSplash() {
    if (_isNavigated) return;

    _isNavigated = true;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const SplashScreen()),
    );
  }
  void _showRestrictedSettingsDialog() {
    if (_isDialogShowing) return;
    _isDialogShowing = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false, // blocks Android back button/gesture from closing it
        child: AlertDialog(
          title: const Text("Enable Permissions"),
          content: const Text(
            "Android is blocking this permission because the app was installed outside the Play Store.\n\n"
                "To fix this:\n"
                "1. Tap 'Open Settings' below\n"
                "2. Tap the ⋮ (3-dot) menu in the top-right corner\n"
                "3. Select 'Allow restricted settings'\n"
                "4. Come back and grant the permission again",
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await openAppSettings();
                // _isDialogShowing stays true here — only cleared once
                // _handlePermissions confirms the permission is actually granted.
              },
              child: const Text("Open Settings"),
            ),
          ],
        ),
      ),
    );
  }
  // void _showRestrictedSettingsDialog() {
  //   if (_isDialogShowing) return; // NEW: don't stack duplicate dialogs
  //   _isDialogShowing = true;
  //
  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (context) => AlertDialog(
  //       title: const Text("Enable Permissions"),
  //       content: const Text(
  //         "Android is blocking this permission because the app was installed outside the Play Store.\n\n"
  //             "To fix this:\n"
  //             "1. Tap 'Open Settings' below\n"
  //             "2. Tap the ⋮ (3-dot) menu in the top-right corner\n"
  //             "3. Select 'Allow restricted settings'\n"
  //             "4. Come back and grant the permission again",
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () async {
  //             Navigator.pop(context);
  //             await openAppSettings();
  //           },
  //           child: const Text("Open Settings"),
  //         ),
  //       ],
  //     ),
  //   ).then((_) {
  //     _isDialogShowing = false; // reset regardless of how dialog was closed
  //   });
  // }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}


// import 'package:di_cqur/repository/sim_details_repo.dart';
// import 'package:di_cqur/service/install_source_service.dart';
// import 'package:di_cqur/views/splash.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:flutter_overlay_window/flutter_overlay_window.dart';
// import 'package:flutter_sim_data/sim_data.dart';
// import 'package:flutter_sim_data/sim_data_model.dart';
// import 'package:permission_handler/permission_handler.dart';
//
// import 'cubits/sim_detail/sim_detail_cubit.dart';
// import 'db/db_model/sim_detail_model.dart';
//
// Future<void> main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   runApp(const MyApp());
// }
//
// class MyApp extends StatelessWidget {
//   const MyApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return const MaterialApp(
//       debugShowCheckedModeBanner: false,
//       title: 'Telephony Demo',
//       home: PermissionGate(),
//     );
//   }
// }
//
//
//
//
// class PermissionGate extends StatefulWidget {
//   const PermissionGate({super.key});
//
//   @override
//   State<PermissionGate> createState() => _PermissionGateState();
// }
//
// class _PermissionGateState extends State<PermissionGate>
//     with WidgetsBindingObserver {
//   bool _isNavigated = false;
//   final SimDetailRepository repository = SimDetailRepository();
//   final List<Permission> _permissions = [
//     Permission.sms,
//     Permission.phone,
//     Permission.notification,
//     Permission.systemAlertWindow,
//     Permission.ignoreBatteryOptimizations
//   ];
//
//   // Cached once per app launch — install source can't change at runtime.
//   bool? _isSideloaded;
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addObserver(this);
//     _handlePermissions();
//   }
//
//   @override
//   void dispose() {
//     WidgetsBinding.instance.removeObserver(this);
//     super.dispose();
//   }
//
//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     if (state == AppLifecycleState.resumed && !_isNavigated) {
//       _handlePermissions();
//     }
//   }
//
//   Future<bool> _isLikelySideloaded() async {
//     if (_isSideloaded != null) return _isSideloaded!;
//     final isPlayStore = await InstallSourceService.isInstalledFromPlayStore();
//     // If the check fails (null), fall back to treating it as sideloaded —
//     // safer to show the restricted-settings dialog unnecessarily than to
//     // silently fail to fix a real block.
//     _isSideloaded = isPlayStore != true;
//     return _isSideloaded!;
//   }
//
//   bool _isSensitivePermission(Permission permission) {
//     return permission == Permission.sms ||
//         permission == Permission.systemAlertWindow ||
//         permission == Permission.phone;
//   }
//
//   Future<void> _handlePermissions() async {
//     if (_isNavigated) return;
//
//     final sideloaded = await _isLikelySideloaded();
//
//     for (Permission permission in _permissions) {
//       final status = await permission.status;
//
//       if (!status.isGranted) {
//         final result = await permission.request();
//
//         if (!result.isGranted) {
//           if (result.isPermanentlyDenied) {
//             _showRestrictedSettingsDialog();
//             return;
//           }
//
//           // Sideloaded install + denied on a Play-Protect-sensitive
//           // permission => almost certainly the restricted-settings block,
//           // not a genuine user "Deny" tap.
//           if (result.isDenied &&
//               sideloaded &&
//               _isSensitivePermission(permission)) {
//             _showRestrictedSettingsDialog();
//             return;
//           }
//
//           return;
//         }
//       }
//     }
//
//     if (!await FlutterOverlayWindow.isPermissionGranted()) {
//       await FlutterOverlayWindow.requestPermission();
//     }
//
//     final sims = await repository.getByUser(1);
//     if (sims == null) {
//       await _openSimSelection();
//     } else {
//       _navigateToSplash();
//     }
//   }
//
//   Future<void> _openSimSelection() async {
//     final simData = await SimData().getSimData();
//
//     if (!mounted) return;
//
//     if (simData.isEmpty) {
//       _navigateToSplash();
//       return;
//     }
//
//     await showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => AlertDialog(
//         title: const Text("Select Primary SIM"),
//         content: SizedBox(
//           width: double.maxFinite,
//           child: SelectSimCard(
//             simData: simData,
//             onTap: (sim) {
//               confirmSim(context, sim);
//               Navigator.pop(context);
//               _navigateToSplash();
//             },
//           ),
//         ),
//       ),
//     );
//   }
//
//   void confirmSim(BuildContext context, SimDataModel sim) {
//     final model = SimDetailModel(
//       userId: 1,
//       carrier: sim.carrierName,
//       subscriptionId: sim.subscriptionId,
//       number: sim.phoneNumber,
//       slot: sim.simSlotIndex,
//     );
//     context.read<SimDetailCubit>().addSim(model);
//   }
//
//   void _navigateToSplash() {
//     if (_isNavigated) return;
//
//     _isNavigated = true;
//
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => const SplashScreen()),
//     );
//   }
//
//   void _showRestrictedSettingsDialog() {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) => AlertDialog(
//         title: const Text("Enable Permissions"),
//         content: const Text(
//           "Android is blocking this permission because the app was installed outside the Play Store.\n\n"
//               "To fix this:\n"
//               "1. Tap 'Open Settings' below\n"
//               "2. Tap the ⋮ (3-dot) menu in the top-right corner\n"
//               "3. Select 'Allow restricted settings'\n"
//               "4. Come back and grant the permission again",
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text("Cancel"),
//           ),
//           TextButton(
//             onPressed: () async {
//               Navigator.pop(context);
//               await openAppSettings();
//             },
//             child: const Text("Open Settings"),
//           ),
//         ],
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return const Scaffold(body: Center(child: CircularProgressIndicator()));
//   }
// }
// class PermissionGate extends StatefulWidget {
//   const PermissionGate({super.key});
//
//   @override
//   State<PermissionGate> createState() => _PermissionGateState();
// }
//
// class _PermissionGateState extends State<PermissionGate>
//     with WidgetsBindingObserver {
//   bool _isNavigated = false;
//   final SimDetailRepository repository = SimDetailRepository();
//   final List<Permission> _permissions = [
//     Permission.sms,
//     Permission.phone,
//     Permission.notification,
//     Permission.systemAlertWindow,
//     Permission.ignoreBatteryOptimizations
//   ];
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addObserver(this);
//     _handlePermissions();
//   }
//
//   @override
//   void dispose() {
//     WidgetsBinding.instance.removeObserver(this);
//     super.dispose();
//   }
//
//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     if (state == AppLifecycleState.resumed && !_isNavigated) {
//       _handlePermissions();
//     }
//   }
//
//   Future<void> _handlePermissions() async {
//     if (_isNavigated) return;
//
//     for (Permission permission in _permissions) {
//       final status = await permission.status;
//       // if (!status.isGranted) {
//       //   final result = await permission.request();
//       //     if (result.isPermanentlyDenied) {
//       //       // On Android 13+, permanently-denied + sideloaded install
//       //       // is very often actually "restricted settings" blocking the prompt
//       //       _showRestrictedSettingsDialog();
//       //     }
//       //     return;
//       //   }
//
//       if (!status.isGranted) {
//         final result = await permission.request();
//
//         if (!result.isGranted) {
//           if (result.isPermanentlyDenied) {
//             _showRestrictedSettingsDialog();
//           //  _showSettingsDialog();
//           }
//           return;
//         }
//       }
//     }
//     if (!await FlutterOverlayWindow.isPermissionGranted()) {
//       await FlutterOverlayWindow.requestPermission();
//     }
//     //
//     //  // All permissions granted
//     final sims = await repository.getByUser(1);
//     if (sims == null) {
//       await _openSimSelection();
//     } else {
//       _navigateToSplash();
//     }
//   }
//
//   Future<void> _openSimSelection() async {
//     final simData = await SimData().getSimData();
//
//     if (!mounted) return;
//
//     if (simData.isEmpty) {
//       _navigateToSplash();
//       return;
//     }
//
//     await showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => AlertDialog(
//         title: const Text("Select Primary SIM"),
//         content: SizedBox(
//           width: double.maxFinite,
//           child: SelectSimCard(
//             simData: simData,
//             onTap: (sim) {
//               confirmSim(context, sim);
//               Navigator.pop(context);
//               _navigateToSplash();
//             },
//           ),
//         ),
//       ),
//     );
//   }
//
//   void confirmSim(BuildContext context, SimDataModel sim) {
//     final model = SimDetailModel(
//       userId: 1,
//       carrier: sim.carrierName,
//       subscriptionId: sim.subscriptionId,
//       number: sim.phoneNumber,
//       slot: sim.simSlotIndex,
//     );
//     print('save sim called inside popup    carrier: ${sim.carrierName}');
//     context.read<SimDetailCubit>().addSim(model);
//   }
//
//   void _navigateToSplash() {
//     if (_isNavigated) return;
//
//     _isNavigated = true;
//
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => const SplashScreen()),
//     );
//   }
//
//   void _showSettingsDialog() {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text("Permission Required"),
//         content: const Text(
//             "This app needs SMS permissions to communicate with your alarm device."),
//         actions: [
//           TextButton(
//             onPressed: () {
//               Navigator.pop(context);
//             },
//             child: const Text("Cancel"),
//           ),
//           TextButton(
//             onPressed: () async {
//               Navigator.pop(context);
//               await openAppSettings();
//             },
//             child: const Text("Open Settings"),
//           ),
//         ],
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return const Scaffold(body: Center(child: CircularProgressIndicator()));
//   }
//   void _showRestrictedSettingsDialog() {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) => AlertDialog(
//         title: const Text("Enable Permissions"),
//         content: const Text(
//           "Android is blocking this permission because the app was installed outside the Play Store.\n\n"
//               "To fix this:\n"
//               "1. Tap 'Open Settings' below\n"
//               "2. Tap the ⋮ (3-dot) menu in the top-right corner\n"
//               "3. Select 'Allow restricted settings'\n"
//               "4. Come back and grant the permission again",
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text("Cancel"),
//           ),
//           TextButton(
//             onPressed: () async {
//               Navigator.pop(context);
//               await openAppSettings(); // opens ACTION_APPLICATION_DETAILS_SETTINGS
//             },
//             child: const Text("Open Settings"),
//           ),
//         ],
//       ),
//     );
//   }
// }

class SelectSimCard extends StatelessWidget {
  final List<SimDataModel> simData;
  final Function(SimDataModel sim) onTap;

  const SelectSimCard({
    super.key,
    required this.simData,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return simData.isEmpty
        ? const Text('No SIM cards found')
        : SingleChildScrollView(
      child: Column(
        children: simData.map((sim) {
          return InkWell(
            onTap: () => onTap(sim),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.sim_card, size: 32),
                      const SizedBox(width: 12),
                      /// 🔹 Prevent Overflow
                      Expanded(
                        child: Text(
                          "${sim.displayName ?? 'SIM'} - ${sim.carrierName ?? 'Carrier'}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      // const Icon(Icons.arrow_forward_ios, size: 14),
                    ],
                  ),
                  const Divider(),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
// import 'package:another_telephony/telephony.dart';
// import 'package:di_cqur/views/splash.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_sim_data/sim_data.dart';
// import 'package:flutter_sim_data/sim_data_model.dart';
// import 'package:permission_handler/permission_handler.dart';
//
// Future<void> main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   runApp(const MyApp());
// }
//
// class MyApp extends StatelessWidget {
//   const MyApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       debugShowCheckedModeBanner: false,
//       title: 'Telephony Demo',
//       theme: ThemeData(useMaterial3: true),
//       home: const PermissionGate(),
//     );
//   }
// }
//
// class PermissionGate extends StatefulWidget {
//   const PermissionGate({super.key});
//
//   @override
//   State<PermissionGate> createState() => _PermissionGateState();
// }
// class _PermissionGateState extends State<PermissionGate>
//     with WidgetsBindingObserver {
//
//   bool _isNavigated = false;
//
//   final List<Permission> _permissions = [
//     Permission.sms,
//     Permission.phone,
//     Permission.notification
//
//    // Permission.notification,
//   ];
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addObserver(this);
//     _handlePermissions();
//   }
//
//   @override
//   void dispose() {
//     WidgetsBinding.instance.removeObserver(this);
//     super.dispose();
//   }
//
//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     if (state == AppLifecycleState.resumed && !_isNavigated) {
//       _handlePermissions();
//     }
//   }
//
//   Future<void> _handlePermissions() async {
//     if (_isNavigated) return; // prevent multiple runs
//
//     for (Permission permission in _permissions) {
//       final status = await permission.status;
//
//       if (!status.isGranted) {
//         final result = await permission.request();
//
//         if (!result.isGranted) {
//           if (result.isPermanentlyDenied) {
//             _showSettingsDialog();
//           }
//           return; // stop if any denied
//         }
//       }
//     }
//
//     // ✅ All permissions granted
//     _isNavigated = true;
//
//     if (mounted) {
//       Navigator.pushReplacement(
//         context,
//         MaterialPageRoute(
//           builder: (_) => const SplashScreen(),
//         ),
//       );
//     }
//   }
//
//   void _showSettingsDialog() {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => AlertDialog(
//         title: const Text("Permission Required"),
//         content: const Text(
//             "All permissions are mandatory. Please enable them from settings."),
//         actions: [
//           TextButton(
//             onPressed: () async {
//               Navigator.pop(context);
//               await openAppSettings();
//             },
//             child: const Text("Open Settings"),
//           ),
//         ],
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return const Scaffold(
//       body: Center(
//         child: CircularProgressIndicator(),
//       ),
//     );
//   }
// }
//
//
//
// /// 🔹 SIM Card UI
// class SelectSimCard extends StatelessWidget {
//   final List<SimDataModel> simData;
//   final Function(SimDataModel sim) onTap;
//
//   const SelectSimCard({
//     super.key,
//     required this.simData,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.all(12),
//       child: simData.isEmpty
//           ? const Text('No SIM cards found')
//           : Column(
//         children: simData.map((sim) {
//           return InkWell(
//             onTap: () => onTap(sim),
//             child: Padding(
//               padding: const EdgeInsets.symmetric(vertical: 10),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     children: [
//                       const Icon(Icons.sim_card, size: 28),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: Text(
//                           sim.displayName ?? 'SIM',
//                           style: const TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ),
//                       const Icon(Icons.arrow_forward_ios, size: 14),
//                     ],
//                   ),
//                   const SizedBox(height: 6),
//                   Text('Carrier: ${sim.carrierName ?? '-'}'),
//                   Text('Number: ${sim.phoneNumber ?? '-'}'),
//                   Text('Country: ${sim.countryCode ?? '-'}'),
//                   Text('Slot: ${sim.simSlotIndex + 1}'),
//                   Text('eSIM: ${sim.isESIM}'),
//                   Text('Subscription ID: ${sim.subscriptionId}'),
//                   const Divider(),
//                 ],
//               ),
//             ),
//           );
//         }).toList(),
//       ),
//     );
//   }
// }
//
// // class SelectSimCard extends StatelessWidget {
// //   final List<SimDataModel> simData;
// //   final VoidCallback onTap;
// //
// //   const SelectSimCard({
// //     super.key,
// //     required this.simData,
// //     required this.onTap,
// //   });
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return Card(
// //       elevation: 4,
// //       shape: RoundedRectangleBorder(
// //         borderRadius: BorderRadius.circular(12),
// //       ),
// //       child: InkWell(
// //         borderRadius: BorderRadius.circular(12),
// //         onTap: simData.isEmpty ? null : onTap,
// //         child: Padding(
// //           padding: const EdgeInsets.all(16),
// //           child: simData.map(()sim)
// //             {Column(
// //             children: [
// //             Text(sim.displayName),
// //             Text(sim.carrierName),
// //             Text(sim.countryCode),
// //             Text(sim.phoneNumber),
// //             Text("${sim.simSlotIndex}"),
// //             Text("${sim.cardId}"),
// //
// //             Text("${sim.isESIM}"),
// //             Text("${sim.subscriptionId}"),
// //             Row(
// //             children: const [
// //             Icon(Icons.sim_card, size: 32),
// //             SizedBox(width: 16),
// //             Expanded(
// //             child: Text(
// //             'Select SIM Card',
// //             style: TextStyle(
// //             fontSize: 16,
// //             fontWeight: FontWeight.w600,
// //             ),
// //             ),
// //             ),
// //             Icon(Icons.arrow_forward_ios, size: 16),
// //             ],
// //             ),
// //             ],
// //             ),
// //             }).toList
// //         ),
// //       ),
// //     );
// //   }
// // }
//
//
//
// //
// //
// // import 'package:another_telephony/telephony.dart';
// // import 'package:di_cqur/test_message.dart';
// // import 'package:di_cqur/views/splash.dart';
// // import 'package:flutter/material.dart';
// // import 'package:flutter_sim_data/sim_data.dart';
// // import 'package:flutter_sim_data/sim_data_model.dart';
// // import 'package:permission_handler/permission_handler.dart';
// // import 'package:flutter/material.dart';
// // import 'package:permission_handler/permission_handler.dart';
// //
// //
// //
// // Future<void> main() async {
// //   WidgetsFlutterBinding.ensureInitialized();
// //   runApp(const MyApp());
// // }
// //
// // class MyApp extends StatelessWidget {
// //   const MyApp({super.key});
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return MaterialApp(
// //       debugShowCheckedModeBanner: false,
// //       title: 'Telephony Demo',
// //       theme: ThemeData(
// //         primarySwatch: Colors.blue,
// //         useMaterial3: true,
// //       ),
// //       home: const PermissionGate(),
// //     );
// //   }
// // }
// //
// //
// // class PermissionGate extends StatefulWidget {
// //   const PermissionGate({super.key});
// //
// //   @override
// //   State<PermissionGate> createState() => _PermissionGateState();
// // }
// //
// // class _PermissionGateState extends State<PermissionGate> {
// //   bool _permissionGranted = false;
// //
// //   @override
// //   void initState() {
// //     super.initState();
// //     _requestPermission();
// //   }
// //
// //   Future<void> _requestPermission() async {
// //     final statuses = await [
// //       Permission.sms,
// //       Permission.phone,
// //     ].request();
// //
// //     final granted =
// //         statuses[Permission.sms]!.isGranted &&
// //             statuses[Permission.phone]!.isGranted;
// //
// //     setState(() => _permissionGranted = granted);
// //   }
// //
// //   Future<int?> showSimSelectionDialog(
// //       BuildContext context,
// //       List<SimDataModel> simData,
// //       ) async {
// //     return showDialog<int>(
// //       context: context,
// //       builder: (context) {
// //         return AlertDialog(
// //           title: const Text('Select SIM Card'),
// //           content: Column(
// //             mainAxisSize: MainAxisSize.min,
// //             children: simData.map((sim) {
// //               return ListTile(
// //                 leading: const Icon(Icons.sim_card),
// //                 title: Text(sim.carrierName ?? 'Unknown Carrier'),
// //                 subtitle: Text('SIM Slot: ${sim.simSlotIndex + 1}'),
// //                 onTap: () {
// //                   Navigator.pop(context, sim.subscriptionId);
// //                 },
// //               );
// //             }).toList(),
// //           ),
// //         );
// //       },
// //     );
// //   }
// //
// //   final Telephony telephony = Telephony.instance;
// //   Future<void> sendFromSpecificSim(BuildContext context) async {
// //     // 1. Request permissions
// //     bool? permissionsGranted =
// //     await telephony.requestPhoneAndSmsPermissions;
// //
// //     if (permissionsGranted != true) {
// //       debugPrint('SMS permission denied');
// //       return;
// //     }
// //
// //     // 2. Fetch SIM data
// //     final simData = await SimData().getSimData();
// //
// //     if (simData.isEmpty) {
// //       debugPrint('No SIM cards found');
// //       return;
// //     }
// //
// //     // 3. Show SIM selection prompt
// //     final int? selectedSubId =
// //     await showSimSelectionDialog(context, simData);
// //
// //     if (selectedSubId == null) {
// //       debugPrint('SIM selection cancelled');
// //       return;
// //     }
// //
// //     // 4. Send SMS from selected SIM
// //     await telephony.sendSms(
// //       to: "1234567890",
// //       message: "Hello from selected SIM!",
// //       subscriptionId: selectedSubId,
// //     );
// //
// //     debugPrint('SMS sent using subscriptionId: $selectedSubId');
// //   }
// //
// //   // Future<void> sendFromSpecificSim() async {
// //   //   // 1. Request permissions first
// //   //   bool? permissionsGranted = await telephony.requestPhoneAndSmsPermissions;
// //   //
// //   //   if (permissionsGranted == true) {
// //   //
// //   //     final _simData = SimData();
// //   //     final List<SimDataModel> simData = await _simData.getSimData();
// //   //
// //   //     if (simData.isNotEmpty) {
// //   //       // 2. Pick your SIM (e.g., the first one, or filter by carrierName)
// //   //       int? mySubId = simData.first.subscriptionId;
// //   //       telephony.sendSms(
// //   //         to: "1234567890",
// //   //         message: "Hello from a specific SIM!",
// //   //         subscriptionId: mySubId, // This is the key parameter
// //   //       );
// //   //     }
// //   //   }
// //   // }
// //   @override
// //   Widget build(BuildContext context) {
// //     if (!_permissionGranted) {
// //       return const Scaffold(
// //         body: Center(
// //           child: Text(
// //             "SMS & Phone permission required",
// //             style: TextStyle(fontSize: 16),
// //           ),
// //         ),
// //       );
// //     }
// //
// //     return Scaffold(
// //       body: Column(
// //         children: [
// //
// //         ],
// //       ),
// //     );
// //     /// 🔥 Launch your SMS command page
// //     // return SplashScreen();const SendCommandPage(
// //     //   phoneNo: "9212346190", // replace with device number
// //     //   passcode: "1234",      // optional
// //     //   protectionType: "passcode", // or null
// //     // );
// //   }
// // }
// // class SelectSimCard extends StatelessWidget {
// //   final List<SimDataModel> simData;
// //   final Function(int subscriptionId) onSimSelected;
// //
// //   const SelectSimCard({
// //     super.key,
// //     required this.simData,
// //     required this.onSimSelected,
// //   });
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return Card(
// //       elevation: 4,
// //       shape: RoundedRectangleBorder(
// //         borderRadius: BorderRadius.circular(12),
// //       ),
// //       child: InkWell(
// //         borderRadius: BorderRadius.circular(12),
// //         onTap: () async {
// //           final int? selectedSubId =
// //           await showSimSelectionDialog(context, simData);
// //
// //           if (selectedSubId != null) {
// //             onSimSelected(selectedSubId);
// //           }
// //         },
// //         child: Padding(
// //           padding: const EdgeInsets.all(16),
// //           child: Row(
// //             children: const [
// //               Icon(Icons.sim_card, size: 32),
// //               SizedBox(width: 16),
// //               Expanded(
// //                 child: Text(
// //                   'Select SIM Card',
// //                   style: TextStyle(
// //                     fontSize: 16,
// //                     fontWeight: FontWeight.w600,
// //                   ),
// //                 ),
// //               ),
// //               Icon(Icons.arrow_forward_ios, size: 16),
// //             ],
// //           ),
// //         ),
// //       ),
// //     );
// //   }
// // }
