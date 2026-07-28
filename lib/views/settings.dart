import 'package:di_cqur/core/app_config.dart';
import 'package:di_cqur/views/settings/device_for_settings.dart';
import 'package:di_cqur/views/settings/disabled_device.dart';
import 'package:di_cqur/views/settings/site_settings_details.dart';
import 'package:di_cqur/views/sms_command_log_screen.dart';
import 'package:di_cqur/views/splash.dart';
import 'package:di_cqur/views/user_register_update.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_sim_data/sim_data.dart';
import 'package:flutter_sim_data/sim_data_model.dart';
import 'package:page_transition/page_transition.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shimmer/shimmer.dart';

import '../cubits/sim_detail/sim_detail_cubit.dart';
import '../cubits/theme_cubit/theme_cubit.dart';
import '../cubits/user/user_cubit.dart';
import '../db/db_model/sim_detail_model.dart';
import '../db/db_model/user_model.dart';
import '../helper/biomatric_check_helper.dart';
import '../repository/auth_db_service.dart';
import '../repository/user_repo.dart';
import '../utils/theme_mapper.dart';
import '../widget/site_settings/card_tile.dart';
import '../widget/site_settings/sim_selection_sheet.dart';
import '../widget/waiting_time_popup.dart';
import 'audit_logs_screen.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool isBiometricEnable = false;
  bool isNotificationEnabled = true;
  List<SimDataModel> simData = [];
  SimDetailModel? selectedSim;
  String? storedPasscode;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _checkPermission();

    final user = await UserRepository().getFirstUser();

    final int userId = int.tryParse(user?.id.toString() ?? '0') ?? 0;

    context.read<SimDetailCubit>().loadByUser(userId);

    storedPasscode = await AuthDbService.getStoredPasscode();
    isBiometricEnable = await AuthDbService.isBiometricEnabled();

    setState(() {});
  }

  Future<void> _checkPermission() async {
    if (await Permission.sms.isGranted && await Permission.phone.isGranted) {
      simData = await SimData().getSimData();
      setState(() {});
    } else {
      await [Permission.sms, Permission.phone].request();
      _checkPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isThemeDark = context.watch<ThemeCubit>().state == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 14,right: 14,top:15,bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section('Site Setting'),
            _card(_updateSiteSettingsTile()),

            _section('Update Mobile user'),
            _card(_updateUserTile()),
            _section('Command Logs'),
            _card(_commandLogTile()),
            // _section('Set Waiting Time'),
            // _card(_waitingTimeTile()),
            // _section('Audit Logs'),
            // _card(_auditLogdTile()),
            _section('Security'),
            _card(_biometricTile(colors)),

            _section('Appearance'),
            _card(_themeTile(isThemeDark, colors)),

            _section('Network'),
            _card(_simTile()),

            _section('About'),
            _card(_aboutTiles()),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  Widget _section(String title) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 12, top: 16),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _card(Widget child) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.surface,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: child,
    );
  }

  // ---------------------------------------------------------------------------
  Widget _updateSiteSettingsTile() {
    return Column(
      children: [
        tile(
          context: context,
          icon: Icons.settings,
          title: 'Site Settings',
          subtitle: 'Ensure your site details correct',
          onTap: () async {
            Navigator.push(
              context,
              PageTransition(
                type: PageTransitionType.rightToLeft,
                child: DeviceSettings(),
              ),
            );
            // final cubit = context.read<UserCubit>();
            // final user = await UserRepository().getById(1);
            // if (!mounted || user == null) return;
            // Navigator.push(
            //   context,
            //   PageTransition(
            //     type: PageTransitionType.rightToLeft,
            //     child: SiteSettingsDetails()
            //   ),
            // );
          },
          isFirst: true,
          isLast: true,
        ),
        tile(
          context: context,
          icon: Icons.settings,
          title: 'Disabled Devices',
          subtitle: 'Manage and disabled devices',
          onTap: () async {
            Navigator.push(
              context,
              PageTransition(
                type: PageTransitionType.rightToLeft,
                child: DisabledDevices(),
              ),
            );
            // final cubit = context.read<UserCubit>();
            // final user = await UserRepository().getById(1);
            // if (!mounted || user == null) return;
            // Navigator.push(
            //   context,
            //   PageTransition(
            //     type: PageTransitionType.rightToLeft,
            //     child: SiteSettingsDetails()
            //   ),
            // );
          },
          isFirst: true,
          isLast: true,
        ),
      ],
    );
  }

  Widget _auditLogdTile() {
    return tile(
      context: context,
      icon: Icons.person,
      title: 'Audit Logs',
      subtitle: 'Your audit logs and trails.',
      onTap: () async {
        Navigator.push(
          context,
          PageTransition(
            type: PageTransitionType.rightToLeft,
            child: AuditLogsPage(),
          ),
        );
      },
      isFirst: true,
      isLast: true,
    );
  }

  Widget _updateUserTile() {
    return tile(
      context: context,
      icon: Icons.person,
      title: 'Update Mobile User',
      subtitle: 'Edit your  details',
      onTap: () async {
        final cubit = context.read<UserCubit>();
        final user = await UserRepository().getById(1);
        if (!mounted || user == null) return;
        Navigator.push(
          context,
          PageTransition(
            type: PageTransitionType.rightToLeft,
            child: BlocProvider.value(
              value: cubit,
              child: UserFormPage(user: user),
            ),
          ),
        );
      },
      isFirst: true,
      isLast: true,
    );
  }

  Widget _commandLogTile() {
    return tile(
      context: context,
      icon:
          Icons.terminal_rounded, // Visual indicator for terminal/command logs
      title: 'Command Logs',
      subtitle: 'View sent history and statuses',
      onTap: () {
        // Grab your existing cubit from the tree context
        // final commandLogCubit = context.read<CommandLogCubit>();

        Navigator.push(
          context,
          PageTransition(
            type: PageTransitionType.rightToLeft,
            child: const CommandLogScreen(),
          ),
        );
      },
      isFirst: false, // Adjust based on its position in your settings/menu list
      isLast: false, // Adjust based on its position in your settings/menu list
    );
  }

  // ---------------------------------------------------------------------------
  // Widget _biometricTile(ColorScheme colors) {
  //   return tile(
  //     context: context,
  //     icon: Icons.fingerprint,
  //     title: 'Biometric Authentication',
  //     subtitle: 'Use fingerprint to unlock',
  //     value: isBiometricEnable,
  //     onChanged: (val) async {
  //       if (val && storedPasscode == null) {
  //         _snack('Please set a passcode first');
  //         return;
  //       }
  //       await AuthDbService.updateBiometric(val);
  //       setState(() => isBiometricEnable = val);
  //     },
  //     isFirst: true,
  //     isLast: true,
  //   );
  // }
  Widget _waitingTimeTile() {
    return tile(
      context: context,
      icon: Icons.timer,
      title: 'Waiting Time',
      subtitle: 'Set delay in seconds',
      onTap: () async {
        await showWaitingTimeDialog(context);
      },
      isFirst: false,
      isLast: true,
    );
  }

  Widget _biometricTile(ColorScheme colors) {
    return tile(
      context: context,
      icon: Icons.fingerprint,
      title: 'Biometric Authentication',
      subtitle: 'Use fingerprint to unlock',
      value: isBiometricEnable,
      onChanged: (val) async {
        if (val) {
          if (storedPasscode == null) {
            _snack('Please set a passcode first');
            return;
          }

          final status = await checkBiometricStatus();

          switch (status) {
            case BiometricStatus.noHardware:
              _snack('No biometric hardware available');
              return;

            case BiometricStatus.notEnrolled:
              _snack('No fingerprint or Face ID enrolled');
              return;

            case BiometricStatus.available:
              break;
          }
        }

        await AuthDbService.updateBiometric(val);

        if (mounted) {
          setState(() => isBiometricEnable = val);
        }
      },
      isFirst: true,
      isLast: true,
    );
  }

  // ---------------------------------------------------------------------------
  Widget _themeTile(bool isThemeDark, ColorScheme colors) {
    // return _tile(
    //   icon: isThemeDark ? Icons.dark_mode : Icons.light_mode,
    //   title: 'Theme Setting',
    //   subtitle:
    //   isThemeDark ? 'Dark theme enabled' : 'Light theme enabled',
    //   value: isThemeDark,
    //   onChanged: (val) {
    //     context
    //         .read<ThemeCubit>()
    //         .setTheme(val ? AppThemeMode.dark : AppThemeMode.light);
    //     //_snack(val ? 'Dark mode enabled' : 'Light mode enabled');
    //   },
    //   isFirst: true,
    //   isLast: true,
    // );
    return tile(
      context: context,
      icon: Icons.color_lens,
      title: 'Theme Setting',
      subtitle: _getThemeText(context),
      onChanged: (_) {},
      onTap: () async {
        final selectedTheme = await _showThemeDialog(context);

        if (selectedTheme != null) {
          context.read<ThemeCubit>().setTheme(selectedTheme);
        }
      },
      isFirst: true,
      isLast: true,
    );
  }

  String _getThemeText(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state;

    switch (themeMode) {
      case ThemeMode.dark:
        return "Dark theme enabled";

      case ThemeMode.light:
        return "Light theme enabled";

      case ThemeMode.system:
        return "Using system theme";
    }
  }

  Future<AppThemeMode?> _showThemeDialog(BuildContext context) {
    final currentTheme = mapToAppThemeMode(context.read<ThemeCubit>().state);

    return showDialog<AppThemeMode>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Select Theme"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<AppThemeMode>(
                title: const Text("System Default"),
                value: AppThemeMode.system,
                groupValue: currentTheme,
                onChanged: (value) => Navigator.pop(context, value),
              ),

              RadioListTile<AppThemeMode>(
                title: const Text("Light"),
                value: AppThemeMode.light,
                groupValue: currentTheme,
                onChanged: (value) => Navigator.pop(context, value),
              ),

              RadioListTile<AppThemeMode>(
                title: const Text("Dark"),
                value: AppThemeMode.dark,
                groupValue: currentTheme,
                onChanged: (value) => Navigator.pop(context, value),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  Widget _simTile() {
    return BlocBuilder<SimDetailCubit, SimDetailState>(
      builder: (context, state) {
        if (state is SimDetailLoading || state is SimDetailInitial) {
          return _tileShimmer();
        }
        print(state.runtimeType);
        final savedSim = state is SimDetailLoaded ? state.sims : null;
        print(savedSim?.number);
        return tile(
          context: context,
          icon: Icons.sim_card,
          title: 'SIM Selection',
          subtitle: savedSim != null
              ? 'Primary SIM: ${savedSim.carrier}'
              : 'No SIM configured',
          onTap: () => openSimSheet(context, savedSim, simData),
          isFirst: true,
          isLast: true,
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  Widget _aboutTiles() {
    return Column(
      children: [
        tile(
          context: context,
          icon: Icons.info_outline,
          title: 'App Version',
          subtitle: AppConfig.version,
          isFirst: true,
        ),
        _divider(),
        tile(
          context: context,
          icon: Icons.logout,
          title: 'Logout',
          subtitle: 'Sign out from app',
          onTap: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const SplashScreen()),
            );
          },
          isLast: true,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------

  Widget _tileShimmer({bool isFirst = false, bool isLast = false}) {
    final colors = Theme.of(context).colorScheme;

    return Shimmer.fromColors(
      baseColor: colors.surfaceVariant,
      highlightColor: colors.surface,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surfaceVariant,
          borderRadius: BorderRadius.vertical(
            top: isFirst ? const Radius.circular(16) : Radius.zero,
            bottom: isLast ? const Radius.circular(16) : Radius.zero,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon placeholder
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 16),

            // Text placeholders
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: double.infinity,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 8),
                  Container(height: 10, width: 120, color: Colors.white),
                ],
              ),
            ),

            // Trailing placeholder
            Container(width: 24, height: 24, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _divider() {
    final colors = Theme.of(context).colorScheme;
    return Divider(color: colors.outlineVariant, height: 1);
  }

  // ---------------------------------------------------------------------------

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }
}

// import 'package:di_cqur/core/app_config.dart';
// import 'package:di_cqur/views/site_setting.dart';
// import 'package:di_cqur/views/site_settings_details.dart';
// import 'package:di_cqur/views/splash.dart';
// import 'package:di_cqur/views/user_register_update.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:flutter_sim_data/sim_data.dart';
// import 'package:flutter_sim_data/sim_data_model.dart';
// import 'package:page_transition/page_transition.dart';
// import 'package:permission_handler/permission_handler.dart';
//
// import '../cubits/sim_detail/sim_detail_cubit.dart';
// import '../cubits/theme_cubit/theme_cubit.dart';
// import '../cubits/user/user_cubit.dart';
// import '../db/db_model/sim_detail_model.dart';
// import '../db/db_model/user_model.dart';
// import '../repository/auth_db_service.dart';
// import '../repository/user_repo.dart';
// import '../shimmers/interactive_tile_in_setting.dart';
//
// class Settings extends StatefulWidget {
//   Settings({super.key});
//
//   @override
//   State<Settings> createState() => _SettingsState();
// }
//
// class _SettingsState extends State<Settings> {
//   bool isBiometricEnable = false;
//   bool isPinEnable = false;
//   //bool isThemeDark = false;
//   String selectedNetwork = 'Airtel';
//   bool isNotificationEnabled = true;
//   bool isAutoSyncEnabled = false;
//   String language = 'English';
//   String autoLockDuration = '2 minutes';
//   String? storedPasscode;
//   UserModel? user;
//   late final currentUserId;
//   //bool isBiometricEnable = false;
//   List<SimDataModel> _simData = [];
//   SimDetailModel? selectedSim;
//   @override
//   void initState() {
//     super.initState();
//     _init();
//   }
//
//   Future<void> _init() async {
//     await _checkPermission();
//     await _loadPasscode();
//     await _loadBiometric();
//   }
//
//   Future<void> _checkPermission() async {
//     final smsStatus = await Permission.sms.status;
//     final phoneStatus = await Permission.phone.status;
//
//     if (smsStatus.isGranted && phoneStatus.isGranted) {
//       final data = await SimData().getSimData();
//       setState(() {
//         _simData = data;
//       });
//     } else {
//       Map<Permission, PermissionStatus> statuses = await [
//         Permission.sms,
//         Permission.phone,
//       ].request();
//
//       if (statuses[Permission.sms]!.isGranted &&
//           statuses[Permission.phone]!.isGranted) {
//         _checkPermission();
//       }
//     }
//   }
//
//
//
//   Future<void> _loadPasscode() async {
//     storedPasscode = await AuthDbService.getStoredPasscode();
//     setState(() {});
//   }
//
//   Future<void> _loadBiometric() async {
//     isBiometricEnable = await AuthDbService.isBiometricEnabled();
//     setState(() {});
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final themeMode = context.watch<ThemeCubit>().state;
//     final bool isThemeDark = themeMode == ThemeMode.dark;
//
//     return Scaffold(
//       appBar: AppBar(
//         title: Text(
//           "Settings",
//           style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
//         ),
//         centerTitle: true,
//         elevation: 0,
//       ),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: const EdgeInsets.all(12.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Security Section
//               _buildSectionHeader('Update user'),
//               _buildUpdateUserCard(),
//
//               _buildSectionHeader('Site Setting'),
//               _buildSiteSettingCard(),
//               _buildSectionHeader('Security'),
//               _buildSecurityCard(),
//               //
//               // const SizedBox(height: 24),
//               //
//               // // Theme Section
//               _buildSectionHeader('Appearance'),
//               _buildThemeCard(),
//               //
//               // const SizedBox(height: 24),
//               //
//               // Network Section
//               _buildSectionHeader('Network'),
//               _buildNetworkCard(),
//
//               // const SizedBox(height: 24),
//               //
//               // // Preferences Section
//               // _buildSectionHeader('Preferences'),
//               // _buildPreferencesCard(),
//               //
//               // const SizedBox(height: 24),
//
//               // About Section
//               _buildSectionHeader('About'),
//               _buildAboutCard(),
//
//               const SizedBox(height: 32),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSectionHeader(String title) {
//     return Padding(
//       padding: const EdgeInsets.only(left: 8.0, bottom: 12),
//       child: Text(
//         title,
//         style: TextStyle(
//           fontSize: 14,
//           fontWeight: FontWeight.w600,
//           color: Colors.grey.shade600,
//           letterSpacing: 0.5,
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSecurityCard() {
//     return Card(
//       elevation: 1,
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: Colors.grey.shade200, width: 1),
//       ),
//       child: Column(
//         children: [
//           _buildInteractiveTile(
//             icon: Icons.fingerprint_rounded,
//             iconColor: Colors.deepPurple,
//             iconBackground: Colors.deepPurple.withOpacity(0.1),
//             title: 'Biometric Authentication',
//             subtitle: 'Use fingerprint or face ID for secure access',
//             value: isBiometricEnable,
//             onChanged: (val) {
//               // 🚫 Block enabling biometric without passcode
//               if (val && storedPasscode == null) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(content: Text('Please set a passcode first')),
//                 );
//                 return;
//               }
//
//               _showConfirmationDialog(
//                 'Biometric Authentication',
//                 val
//                     ? 'This will enable biometric authentication for secure access to the app.'
//                     : 'This will disable biometric authentication. You will need to use your passcode.',
//                 () async {
//                   HapticFeedback.lightImpact();
//
//                   // 🔐 Persist change
//                   await AuthDbService.updateBiometric(val);
//
//                   if (!mounted) return;
//
//                   setState(() => isBiometricEnable = val);
//
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     SnackBar(
//                       content: Text(
//                         val
//                             ? 'Biometric authentication enabled'
//                             : 'Biometric authentication disabled',
//                       ),
//                     ),
//                   );
//                 },
//               );
//             },
//             isFirst: true,
//           ),
//
//           // Biometric Tile
//           // _buildInteractiveTile(
//           //   icon: Icons.fingerprint_rounded,
//           //   iconColor: Colors.deepPurple,
//           //   iconBackground: Colors.deepPurple.withOpacity(0.1),
//           //   title: 'Biometric Authentication',
//           //   subtitle: 'Use fingerprint or face ID for secure access',
//           //   value: isBiometricEnable,
//           //   onChanged: (val) {
//           //     _showConfirmationDialog(
//           //       'Biometric Authentication',
//           //       'This will enable biometric authentication for secure access to the app.',
//           //       () {
//           //         setState(() => isBiometricEnable = val);
//           //         HapticFeedback.lightImpact();
//           //       },
//           //     );
//           //   },
//           //   isFirst: true,
//           // ),
//
//           // _buildDivider(),
//           //
//           // // PIN Tile
//           // _buildInteractiveTile(
//           //   icon: Icons.pin_outlined,
//           //   iconColor: Colors.blue,
//           //   iconBackground: Colors.blue.withOpacity(0.1),
//           //   title: 'PIN Protection',
//           //   subtitle: 'Enable PIN code for additional security',
//           //   value: isPinEnable,
//           //   onChanged: (val) {
//           //     _showConfirmationDialog(
//           //       'PIN Protection',
//           //       'You will be prompted to set up a PIN code for enhanced security.',
//           //       () {
//           //         setState(() => isPinEnable = val);
//           //         HapticFeedback.lightImpact();
//           //       },
//           //     );
//           //   },
//           //),
//
//           // _buildDivider(),
//           //
//           // // Auto Lock Tile
//           // _buildInteractiveTile(
//           //   icon: Icons.lock_clock_outlined,
//           //   iconColor: Colors.orange,
//           //   iconBackground: Colors.orange.withOpacity(0.1),
//           //   title: 'Auto Lock',
//           //   subtitle: 'Lock app automatically after 2 minutes',
//           //   trailing: _buildDropdownButton(
//           //     value: '2 minutes',
//           //     onChanged: (value) {},
//           //     items: const [
//           //       '30 seconds',
//           //       '1 minute',
//           //       '2 minutes',
//           //       '5 minutes',
//           //     ],
//           //   ),
//           //   onTap: () {
//           //     HapticFeedback.lightImpact();
//           //     // Show auto lock options
//           //   },
//           //   isLast: true,
//           // ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildUpdateUserCard() {
//     return Card(
//       elevation: 1,
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: Colors.grey.shade200, width: 1),
//       ),
//       child: Column(
//         children: [
//           _buildInteractiveTile(
//             icon: Icons.update,
//             iconColor: Colors.white,
//             iconBackground: Colors.blueAccent,
//             title: 'Update User',
//             subtitle: 'Ensure details are correct',
//             onTap: () async {
//               final cubit = context.read<UserCubit>();
//
//               final UserModel? user = await UserRepository().getById(
//                 1,
//               ); // example
//
//               if (user == null) {
//                 ScaffoldMessenger.of(
//                   context,
//                 ).showSnackBar(const SnackBar(content: Text('User not found')));
//                 return;
//               }
//               HapticFeedback.lightImpact();
//               Navigator.push(
//                 context,
//                 PageTransition(
//                   type: PageTransitionType.rightToLeft,
//                   child: BlocProvider.value(
//                     value: cubit,
//                     child: UserFormPage(user: user), // 👈 EDIT MODE
//                   ),
//                 ),
//               );
//             },
//             // onTap: () {
//             //
//             //   HapticFeedback.lightImpact();
//             //   Navigator.push(
//             //     context,
//             //     PageTransition(
//             //       type: PageTransitionType.rightToLeft,
//             //       child: const UserFormPage(),
//             //     ),
//             //   );
//             //   // Show version info
//             // },
//             isFirst: true,
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildSiteSettingCard() {
//     return Card(
//       elevation: 1,
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: Colors.grey.shade200, width: 1),
//       ),
//       child: Column(
//         children: [
//           _buildInteractiveTile(
//             icon: Icons.logout,
//             iconColor: Colors.white,
//             iconBackground: Colors.blueAccent,
//             title: 'Site Settings',
//             subtitle: 'Setting up site ',
//             onTap: () {
//               HapticFeedback.lightImpact();
//               Navigator.push(
//                 context,
//                 PageTransition(
//                   type: PageTransitionType.rightToLeft,
//                   child: SiteSettingsDetails(),//const SiteSetting(),
//                 ),
//               );
//               // Show version info
//             },
//             isFirst: true,
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildThemeCard() {
//     return Card(
//       elevation: 1,
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: Colors.grey.shade200, width: 1),
//       ),
//       child: Column(
//         children: [
//           // Dark Mode Tile
//           // 🌙 Dark Mode Tile
//           _buildInteractiveTile(
//             icon: isThemeDark
//                 ? Icons.dark_mode_rounded
//                 : Icons.light_mode_rounded,
//             iconColor: isThemeDark ? Colors.indigo : Colors.amber,
//             iconBackground: isThemeDark
//                 ? Colors.indigo.withOpacity(0.1)
//                 : Colors.amber.withOpacity(0.1),
//             title: 'Dark Mode',
//             subtitle: isThemeDark
//                 ? 'Dark theme enabled'
//                 : 'Light theme enabled',
//             value: isThemeDark,
//             onChanged: (val) {
//               HapticFeedback.lightImpact();
//
//               context.read<ThemeCubit>().setTheme(
//                 val ? AppThemeMode.dark : AppThemeMode.light,
//               );
//
//               _showSnackbar(
//                 val ? 'Dark mode enabled' : 'Light mode enabled',
//                 Icons.palette_outlined,
//               );
//             },
//             isFirst: true,
//           ),
//
//           _buildDivider(),
//
//           // _buildInteractiveTile(
//           //   icon: isThemeDark
//           //       ? Icons.dark_mode_rounded
//           //       : Icons.light_mode_rounded,
//           //   iconColor: isThemeDark ? Colors.indigo : Colors.amber,
//           //   iconBackground: isThemeDark
//           //       ? Colors.indigo.withOpacity(0.1)
//           //       : Colors.amber.withOpacity(0.1),
//           //   title: 'Dark Mode',
//           //   subtitle: isThemeDark
//           //       ? 'Dark theme enabled'
//           //       : 'Light theme enabled',
//           //   value: isThemeDark,
//           //   onChanged: (val) {
//           //     setState(() => isThemeDark = val);
//           //     HapticFeedback.lightImpact();
//           //     _showSnackbar(
//           //       val ? 'Dark mode enabled' : 'Light mode enabled',
//           //       Icons.palette_outlined,
//           //     );
//           //   },
//           //   isFirst: true,
//           // ),
//
//           _buildDivider(),
//
//           // Accent Color Tile
//           _buildInteractiveTile(
//             icon: Icons.color_lens_outlined,
//             iconColor: Colors.pink,
//             iconBackground: Colors.pink.withOpacity(0.1),
//             title: 'Accent Color',
//             subtitle: 'Customize app accent color',
//             trailing: _buildColorPreview(),
//             onTap: () {
//               HapticFeedback.lightImpact();
//               // Show color picker
//             },
//             isLast: true,
//           ),
//         ],
//       ),
//     );
//   }
//   Widget _buildNetworkCard() {
//     return Card(
//       elevation: 1,
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: Colors.grey.shade200, width: 1),
//       ),
//       child: Column(
//         children: [
//           BlocBuilder<SimDetailCubit, SimDetailState>(
//             builder: (context, state) {
//               bool isDataAvailable = state is SimDetailLoaded && state.sims != null;
//
//               // Sync local selectedNetwork with state if data exists
//               if (isDataAvailable) {
//                 selectedNetwork = state.sims!.carrier;
//               }
//
//               return _buildInteractiveTile(
//                 isFirst: true,
//                 icon: Icons.sim_card_outlined,
//                 iconColor: Colors.green,
//                 iconBackground: Colors.green.withOpacity(0.1),
//                 title: 'SIM Selection',
//                 subtitle: isDataAvailable
//                     ? 'Primary SIM: $selectedNetwork'
//                     : 'No SIM configured',
//                 onTap:() =>_openSimCardSelector(context ,state )
//                 // _buildDropdownButton(
//                 //   value: selectedNetwork,
//                 //   hint: 'Select SIM',
//                 //   items: _simData.map((e) => e.carrierName).toList(),
//                 //   onChanged: (String? value) {
//                 //     if (value == null || value == selectedNetwork) return;
//                 //
//                 //     // Find the full model from your local hardware list (_simData)
//                 //     final hardwareSim = _simData.firstWhere((e) => e.carrierName == value);
//                 //
//                 //     // Prepare the model for the DB
//                 //     final newSimEntry = SimDetailModel(
//                 //       id: isDataAvailable ? state.sims!.id : null, // Keep ID for update
//                 //       userId: 1,
//                 //       carrier: hardwareSim.carrierName,
//                 //       subscriptionId: hardwareSim.subscriptionId,
//                 //       number: hardwareSim.phoneNumber,
//                 //       slot: hardwareSim.simSlotIndex,
//                 //     );
//                 //
//                 //     _showConfirmationDialog(
//                 //       isDataAvailable ? "Update SIM Details" : "Setup SIM",
//                 //       "Do you want to set $value as your primary SIM?",
//                 //           () {
//                 //         if (isDataAvailable) {
//                 //           context.read<SimDetailCubit>().updateSim(newSimEntry);
//                 //         } else {
//                 //           context.read<SimDetailCubit>().addSim(newSimEntry);
//                 //         }
//                 //       },
//                 //     );
//                 //   },
//                 // ),
//               );
//             },
//           ),
//           // _buildDivider(),
//           // _buildInteractiveTile(
//           //   isLast: true,
//           //   icon: Icons.sync_rounded,
//           //   iconColor: isAutoSyncEnabled ? Colors.teal : Colors.grey,
//           //   iconBackground: isAutoSyncEnabled ? Colors.teal.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
//           //   title: 'Auto Sync',
//           //   subtitle: isAutoSyncEnabled ? 'Syncing every 30 minutes' : 'Sync manually',
//           //   value: isAutoSyncEnabled,
//           //   onChanged: (val) {
//           //     setState(() => isAutoSyncEnabled = val);
//           //     HapticFeedback.lightImpact();
//           //   },
//           // ),
//         ],
//       ),
//     );
//   }
//   void _openSimCardSelector(
//       BuildContext context,
//       SimDetailState state,
//       ) {
//     final SimDetailModel? savedSim = state is SimDetailLoaded ? state.sims : null;
//
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.transparent, // Required for custom shape
//       builder: (_) {
//         return Container(
//           decoration: const BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
//           ),
//           padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               // Handle bar for visual polish
//               Container(
//                 width: 40,
//                 height: 4,
//                 margin: const EdgeInsets.only(bottom: 20),
//                 decoration: BoxDecoration(
//                   color: Colors.grey.shade300,
//                   borderRadius: BorderRadius.circular(2),
//                 ),
//               ),
//
//               Text(
//                 "Select Primary SIM",
//                 style: TextStyle(
//                   fontSize: 18,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.grey.shade800,
//                 ),
//               ),
//               const SizedBox(height: 16),
//
//               ..._simData.map((sim) {
//                 final bool isSlotOne = sim.simSlotIndex == 0 || sim.simSlotIndex == 1;
//                 final Color themeColor = isSlotOne ? Colors.blue : Colors.purple;
//                 final bool isSelected = savedSim != null && savedSim.slot == sim.simSlotIndex;
//
//                 return Padding(
//                   padding: const EdgeInsets.only(bottom: 12),
//                   child: InkWell(
//                     onTap: () {
//                       Navigator.pop(context);
//                       _confirmSimChange(sim, savedSim);
//                     },
//                     borderRadius: BorderRadius.circular(16),
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 200),
//                       padding: const EdgeInsets.all(16),
//                       decoration: BoxDecoration(
//                         color: isSelected ? themeColor.withOpacity(0.05) : Colors.white,
//                         borderRadius: BorderRadius.circular(16),
//                         border: Border.all(
//                           color: isSelected ? themeColor : Colors.grey.shade200,
//                           width: 1.5,
//                         ),
//                       ),
//                       child: Row(
//                         children: [
//                           // Colorful Icon Container
//                           Container(
//                             width: 48,
//                             height: 48,
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 colors: [themeColor.withOpacity(0.7), themeColor],
//                                 begin: Alignment.topLeft,
//                                 end: Alignment.bottomRight,
//                               ),
//                               borderRadius: BorderRadius.circular(12),
//                             ),
//                             child: const Icon(Icons.sim_card_rounded, color: Colors.white, size: 26),
//                           ),
//                           const SizedBox(width: 16),
//
//                           // Text Content
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(
//                                   '${sim.carrierName}',
//                                   style: TextStyle(
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.bold,
//                                     color: Colors.grey.shade800,
//                                   ),
//                                 ),
//                                 Text(
//                                   'Slot ${sim.simSlotIndex+1} • ${sim.phoneNumber ?? "No Number"}',
//                                   style: TextStyle(
//                                     fontSize: 13,
//                                     color: Colors.grey.shade600,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//
//                           // Selection Indicator
//                           if (isSelected)
//                             Icon(Icons.check_circle_rounded, color: themeColor, size: 28)
//                           else
//                             Icon(Icons.circle_outlined, color: Colors.grey.shade300, size: 28),
//                         ],
//                       ),
//                     ),
//                   ),
//                 );
//               }).toList(),
//               const SizedBox(height: 20), // Bottom padding
//             ],
//           ),
//         );
//       },
//     );
//   }
//
//   void _confirmSimChange(
//       dynamic sim,
//       SimDetailModel? savedSim,
//       ) {
//     final newSimEntry = SimDetailModel(
//       id: savedSim?.id,
//       userId: 1,
//       carrier: sim.carrierName,
//       subscriptionId: sim.subscriptionId,
//       number: sim.phoneNumber,
//       slot: sim.simSlotIndex,
//     );
//
//     _showConfirmationDialog(
//       savedSim == null ? "Setup SIM" : "Update SIM Details",
//       "Do you want to set ${sim.carrierName} (SIM ${sim.simSlotIndex}) as your primary SIM?",
//           () {
//         if (savedSim == null) {
//           context.read<SimDetailCubit>().addSim(newSimEntry);
//         } else {
//           context.read<SimDetailCubit>().updateSim(newSimEntry);
//         }
//       },
//     );
//   }
//
//   Widget _buildPreferencesCard() {
//     return Card(
//       elevation: 1,
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: Colors.grey.shade200, width: 1),
//       ),
//       child: Column(
//         children: [
//           // Notifications Tile
//           _buildInteractiveTile(
//             icon: Icons.notifications_active_outlined,
//             iconColor: isNotificationEnabled ? Colors.red : Colors.grey,
//             iconBackground: isNotificationEnabled
//                 ? Colors.red.withOpacity(0.1)
//                 : Colors.grey.withOpacity(0.1),
//             title: 'Notifications',
//             subtitle: isNotificationEnabled
//                 ? 'Notifications enabled'
//                 : 'Notifications disabled',
//             value: isNotificationEnabled,
//             onChanged: (val) {
//               setState(() => isNotificationEnabled = val);
//               HapticFeedback.lightImpact();
//               _showSnackbar(
//                 val ? 'Notifications enabled' : 'Notifications disabled',
//                 Icons.notifications_rounded,
//               );
//             },
//             isFirst: true,
//           ),
//
//           _buildDivider(),
//
//           // Language Tile
//           _buildInteractiveTile(
//             icon: Icons.language_outlined,
//             iconColor: Colors.blue,
//             iconBackground: Colors.blue.withOpacity(0.1),
//             title: 'Language',
//             subtitle: 'Current: $language',
//             trailing: _buildDropdownButton(
//               value: language,
//               onChanged: (value) {
//                 setState(() => language = value!);
//                 HapticFeedback.lightImpact();
//               },
//               items: ['English', 'Spanish', 'French', 'German'],
//             ),
//             onTap: () {
//               HapticFeedback.lightImpact();
//               // Show language selection
//             },
//           ),
//
//           _buildDivider(),
//
//           // Data Usage Tile
//           _buildInteractiveTile(
//             icon: Icons.data_usage_rounded,
//             iconColor: Colors.deepOrange,
//             iconBackground: Colors.deepOrange.withOpacity(0.1),
//             title: 'Data Usage',
//             subtitle: 'Monitor app data consumption',
//             trailing: Text(
//               '156 MB',
//               style: TextStyle(
//                 color: Colors.grey.shade600,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//             onTap: () {
//               HapticFeedback.lightImpact();
//               // Show data usage details
//             },
//             isLast: true,
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildAboutCard() {
//     return Card(
//       elevation: 1,
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(16),
//         side: BorderSide(color: Colors.grey.shade200, width: 1),
//       ),
//       child: Column(
//         children: [
//           _buildInteractiveTile(
//             icon: Icons.logout,
//             iconColor: Colors.white,
//             iconBackground: Colors.blueAccent,
//             title: 'Log out',
//             subtitle: 'Log out to close',
//             onTap: () {
//               HapticFeedback.lightImpact();
//               Navigator.pushReplacement(
//                 context,
//                 PageTransition(
//                   type: PageTransitionType.rightToLeft,
//                   child: const SplashScreen(),
//                 ),
//               );
//               // Show version info
//             },
//             isFirst: true,
//           ),
//           _buildInteractiveTile(
//             icon: Icons.info_outline_rounded,
//             iconColor: Colors.grey.shade700,
//             iconBackground: Colors.grey.shade100,
//             title: 'App Version',
//             subtitle: 'Current version: ${AppConfig.version}',
//             onTap: () {
//               HapticFeedback.lightImpact();
//               // Show version info
//             },
//             isFirst: true,
//           ),
//
//           _buildDivider(),
//
//           _buildInteractiveTile(
//             icon: Icons.privacy_tip_outlined,
//             iconColor: Colors.grey.shade700,
//             iconBackground: Colors.grey.shade100,
//             title: 'Privacy Policy',
//             subtitle: 'View our privacy policy',
//             onTap: () {
//               HapticFeedback.lightImpact();
//               // Open privacy policy
//             },
//           ),
//
//           _buildDivider(),
//
//           _buildInteractiveTile(
//             icon: Icons.help_outline_rounded,
//             iconColor: Colors.grey.shade700,
//             iconBackground: Colors.grey.shade100,
//             title: 'Help & Support',
//             subtitle: 'Get help or contact support',
//             onTap: () {
//               HapticFeedback.lightImpact();
//               // Open help center
//             },
//             isLast: true,
//           ),
//         ],
//       ),
//     );
//   }
//   Widget _buildInteractiveTile({
//     required IconData icon,
//     required Color iconColor,
//     required Color iconBackground,
//     required String title,
//     required String subtitle,
//     bool? value,
//     ValueChanged<bool>? onChanged,
//     Widget? trailing,
//     VoidCallback? onTap,
//     bool isFirst = false,
//     bool isLast = false,
//   }) {
//     return Material(
//       color: Colors.transparent,
//       child: InkWell(
//         onTap: onTap,
//         borderRadius: BorderRadius.vertical(
//           top: isFirst ? const Radius.circular(16) : Radius.zero,
//           bottom: isLast ? const Radius.circular(16) : Radius.zero,
//         ),
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//           child: Row(
//             crossAxisAlignment: CrossAxisAlignment.center, // Align items vertically center
//             children: [
//               // Icon Container
//               Container(
//                 width: 40,
//                 height: 40,
//                 decoration: BoxDecoration(
//                   color: iconBackground,
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: Icon(icon, color: iconColor, size: 20),
//               ),
//
//               const SizedBox(width: 12),
//
//               // Text Content - Expanded takes available space without squishing
//               Expanded(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min, // Prevents vertical stretching
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       title,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.grey.shade800,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       subtitle,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.grey.shade500,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//
//               const SizedBox(width: 8),
//
//               // Trailing Section - Constrained to prevent pushing text out
//               if (trailing != null)
//                 Container(
//                   constraints: const BoxConstraints(maxWidth: 120), // Limits dropdown width
//                   child: trailing,
//                 ),
//
//               if (value != null)
//                 Transform.scale(
//                   scale: 0.8,
//                   child: Switch.adaptive(
//                     value: value,
//                     onChanged: onChanged,
//                     activeColor: Colors.blue,
//                   ),
//                 ),
//
//               if (trailing == null && value == null)
//                 Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//
//   Widget _buildDivider() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       child: Divider(height: 1, color: Colors.grey.shade200),
//     );
//   }
//
//   Widget _buildDropdownButton({
//     required String value,
//     required ValueChanged<String?> onChanged,
//     required List<String> items,
//     String? hint,
//   }) {
//     final bool hasItems = items.isNotEmpty;
//
//     return DropdownButtonHideUnderline(
//       child: DropdownButton<String>(
//         value: hasItems && items.contains(value) ? value : null,
//         isExpanded: true,
//         hint: Text(
//           hint ?? 'Select',
//           style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
//         ),
//         icon: Icon(Icons.arrow_drop_down_rounded, color: Colors.grey.shade600),
//         elevation: 2,
//         style: TextStyle(
//           fontSize: 14,
//           color: Colors.grey.shade800,
//           fontWeight: FontWeight.w500,
//         ),
//         onChanged: hasItems ? onChanged : null, // 🔒 disable if empty
//         items: items
//             .map((v) => DropdownMenuItem<String>(value: v, child: Text(v)))
//             .toList(),
//       ),
//     );
//   }
//
//
//
//   Widget _buildColorPreview() {
//     return Container(
//       width: 24,
//       height: 24,
//       decoration: BoxDecoration(
//         color: Colors.blue,
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Colors.grey.shade300),
//       ),
//     );
//   }
//
//   void _showConfirmationDialog(
//     String title,
//     String message,
//     VoidCallback onConfirm,
//   ) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: Text(title),
//         content: Text(message),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               Navigator.pop(context);
//               onConfirm();
//             },
//             style: ElevatedButton.styleFrom(
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(12),
//               ),
//             ),
//             child: Text('Confirm'),
//           ),
//         ],
//       ),
//     );
//   }
//
//   void _showSnackbar(String message, IconData icon) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Row(
//           children: [
//             Icon(icon, size: 20, color: Colors.white),
//             const SizedBox(width: 12),
//             Text(message),
//           ],
//         ),
//         duration: const Duration(seconds: 2),
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         backgroundColor: Colors.grey.shade800,
//       ),
//     );
//   }
// }
