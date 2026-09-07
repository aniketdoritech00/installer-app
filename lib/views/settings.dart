import 'package:di_cqur/db/database_helper.dart';
import 'package:di_cqur/model/sim_info_model.dart';
import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/settings/device_for_settings.dart';
import 'package:di_cqur/views/settings/disabled_device.dart';
import 'package:di_cqur/ui/screens/commands/ui/command_log_screen.dart';
import 'package:di_cqur/views/splash.dart';
import 'package:di_cqur/views/user_register_update.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shimmer/shimmer.dart';
import '../cubits/sim_detail/sim_detail_cubit.dart';
import '../cubits/theme_cubit/theme_cubit.dart';
import '../cubits/user/user_cubit.dart';
import '../db/db_model/sim_detail_model.dart';
import '../helper/biometric_helper.dart';
import '../repository/auth_db_service.dart';
import '../repository/user_repo.dart';
import '../utils/theme_mapper.dart';
import '../widget/site_settings/sim_selection_sheet.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool isBiometricEnable = false;
  bool isNotificationEnabled = true;
  List<SimInfoModel> simData = [];
  SimDetailModel? selectedSim;
  String? storedPasscode;
  UserModel? user;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _checkPermission();

    final user = await UserRepository().getFirstUser();
    final int userId = int.tryParse(user?.id.toString() ?? '0') ?? 0;

    if (mounted) {
      context.read<SimDetailCubit>().loadByUser(userId);
    }

    storedPasscode = await AuthDbService.getStoredPasscode();
    isBiometricEnable = await AuthDbService.isBiometricEnabled();

    if (mounted) setState(() {});
  }

  Future<void> _checkPermission() async {
    if (await Permission.sms.isGranted && await Permission.phone.isGranted) {
      // simData = await SimData().getSimData();

      simData = await SimSmsService.getSimList();
      print('get SIM list done: ${simData.length}');
      for (final sim in simData) {
        print(sim); // uses toString() -> SimInfo(subId: 1, slotIndex: 0, ...)
      }
      if (mounted) setState(() {});
    } else {
      await [Permission.sms, Permission.phone].request();
      _checkPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isThemeDark = context.watch<ThemeCubit>().state == ThemeMode.dark;

    return Scaffold(
      backgroundColor: colors.background, // Softer background to make cards pop
      appBar: AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Settings',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: colors.onSurface,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('Site Management'),
            _buildGroupCard([
              _buildSiteSettingsTile(),
              _buildDisabledDevicesTile(),
            ]),

            _buildSectionHeader('Account & Activity'),
            _buildGroupCard([
              _buildUpdateUserTile(),
              _buildCommandLogTile(),
              // _buildAuditLogTile(), // Uncomment if needed
            ]),

            _buildSectionHeader('Security'),
            _buildGroupCard([
              _buildBiometricTile(),
              // _buildWaitingTimeTile(), // Uncomment if needed
            ]),

            _buildSectionHeader('Preferences'),
            _buildGroupCard([_buildThemeTile(isThemeDark), _buildSimTile()]),

            _buildSectionHeader('About'),
            _buildGroupCard([_buildAppVersionTile(), _buildLogoutTile()]),

            120.verticalSpace,
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // UI Helpers
  // ---------------------------------------------------------------------------

  Widget _buildSectionHeader(String title) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 8, top: 15),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: colors.onSurfaceVariant.withOpacity(0.7),
        ),
      ),
    );
  }

  Widget _buildGroupCard(List<Widget> children) {
    final colors = Theme.of(context).colorScheme;

    // Add dividers between items
    final List<Widget> itemsWithDividers = [];
    for (int i = 0; i < children.length; i++) {
      itemsWithDividers.add(children[i]);
      if (i < children.length - 1) {
        itemsWithDividers.add(
          Padding(
            padding: const EdgeInsets.only(left: 56), // Align divider with text
            child: Divider(
              height: 1,
              color: colors.outlineVariant.commonOpacity(0.2),
            ),
          ),
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.2),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(children: itemsWithDividers),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Individual Tiles
  // ---------------------------------------------------------------------------

  Widget _buildSiteSettingsTile() {
    return _CustomTile(
      icon: Icons.domain,
      iconColor: Colors.blue,
      title: 'Site Settings',
      subtitle: 'Ensure your site details are correct',
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          PageTransition(
            type: PageTransitionType.rightToLeft,
            child: const DeviceSettings(),
          ),
        );
      },
    );
  }

  Widget _buildDisabledDevicesTile() {
    return _CustomTile(
      icon: Icons.phonelink_erase,
      iconColor: Colors.redAccent,
      title: 'Disabled Devices',
      subtitle: 'Manage disabled devices',
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          PageTransition(
            type: PageTransitionType.rightToLeft,
            child: const DisabledDevices(),
          ),
        );
      },
    );
  }

  Widget _buildUpdateUserTile() {
    return _CustomTile(
      icon: Icons.person_outline,
      iconColor: Colors.orange,
      title: 'Update Mobile User',
      subtitle: 'Edit your profile details',
      onTap: () async {
        HapticFeedback.selectionClick();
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
    );
  }

  Widget _buildCommandLogTile() {
    return _CustomTile(
      icon: Icons.terminal_rounded,
      iconColor: Colors.green,
      title: 'Command Logs',
      subtitle: 'View sent history and statuses',
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          PageTransition(
            type: PageTransitionType.rightToLeft,
            child: CommandLogScreen(mobileNo: ''),
          ),
        );
      },
    );
  }

  Widget _buildBiometricTile() {
    return _CustomTile(
      icon: Icons.fingerprint,
      iconColor: Colors.deepPurple,
      title: 'Biometric Authentication',
      subtitle: 'Use fingerprint to unlock',
      trailing: Switch.adaptive(
        value: isBiometricEnable,
        activeColor: Colors.deepPurple,
        onChanged: (val) async {
          HapticFeedback.lightImpact();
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
      ),
    );
  }

  Widget _buildThemeTile(bool isThemeDark) {
    return _CustomTile(
      icon: isThemeDark ? Icons.dark_mode : Icons.light_mode,
      iconColor: isThemeDark ? Colors.indigo : Colors.amber,
      title: 'Theme Setting',
      subtitle: _getThemeText(context),
      onTap: () async {
        HapticFeedback.selectionClick();
        final selectedTheme = await _showThemeDialog(context);
        if (selectedTheme != null && mounted) {
          context.read<ThemeCubit>().setTheme(selectedTheme);
        }
      },
    );
  }

  Widget _buildSimTile() {
    return BlocBuilder<SimDetailCubit, SimDetailState>(
      builder: (context, state) {
        if (state is SimDetailLoading || state is SimDetailInitial) {
          return const _TileShimmer();
        }
        final savedSim = state is SimDetailLoaded ? state.sims : null;

        return _CustomTile(
          icon: Icons.sim_card,
          iconColor: Colors.teal,
          title: 'SIM Selection',
          subtitle: savedSim != null
              ? 'Primary SIM: ${savedSim.carrier}'
              : 'No SIM configured',
          onTap: () {
            HapticFeedback.selectionClick();
            openSimSheet(
              context,
              savedSim: savedSim,
              simData,
              isInitial: false,
            );
          },
        );
      },
    );
  }

  Widget _buildAppVersionTile() {
    return _CustomTile(
      icon: Icons.info_outline,
      iconColor: Colors.grey.shade600,
      title: 'App Version',
      subtitle: AppConfig.version,
      trailing: const SizedBox.shrink(), // No arrow for info tiles
    );
  }

  Widget _buildLogoutTile() {
    return _CustomTile(
      icon: Icons.logout,
      iconColor: Colors.red,
      title: 'Logout',
      subtitle: 'Sign out securely from the app',
      onTap: () {
        HapticFeedback.heavyImpact();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SplashScreen()),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Helper Methods
  // ---------------------------------------------------------------------------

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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            "Select Theme",
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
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

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Custom Tile Component
// -----------------------------------------------------------------------------

class _CustomTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _CustomTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(
                Icons.chevron_right,
                color: colors.onSurfaceVariant.withOpacity(0.5),
              ),
          ],
        ),
      ),
    );
  }
}

class _TileShimmer extends StatelessWidget {
  const _TileShimmer();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Shimmer.fromColors(
      baseColor: colors.surfaceVariant,
      highlightColor: colors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 14, width: 140, color: Colors.white),
                  const SizedBox(height: 8),
                  Container(height: 12, width: 100, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
