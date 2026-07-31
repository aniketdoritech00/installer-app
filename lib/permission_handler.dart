import 'package:di_cqur/model/sim_info_model.dart';
import 'package:di_cqur/repository/sim_details_repo.dart';
import 'package:di_cqur/service/install_source_service.dart';
import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:di_cqur/views/splash.dart';
import 'package:di_cqur/widget/site_settings/sim_selection_sheet.dart';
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
    Permission.ignoreBatteryOptimizations,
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

  Future<bool> hasPhoneStatePermission() async {
    final status = await Permission.phone.status;
    if (status.isGranted) return true;

    final result = await Permission.phone.request();
    return result.isGranted;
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

    final simData = await SimSmsService.getSimList();

    if (!mounted) return;

    if (simData.isEmpty) {
      _navigateToSplash();
      return;
    }

    openSimSheet(context, simData,isInitial: true);
    // await showDialog(
    //   context: context,
    //   barrierDismissible: false,
    //   builder: (_) => AlertDialog(
    //     title: const Text("Select Primary SIM"),
    //     content: SizedBox(
    //       width: double.maxFinite,
    //       child: SelectSimCard(
    //         simData: simData,
    //         onTap: (sim) {
    //           SimDetailRepository().confirmSim(context, sim);
    //           Navigator.pop(context);
    //           _navigateToSplash();
    //         },
    //       ),
    //     ),
    //   ),
    // );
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

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class SelectSimCard extends StatelessWidget {
  final List<SimInfoModel> simData;
  final Function(SimInfoModel sim) onTap;

  const SelectSimCard({super.key, required this.simData, required this.onTap});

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
