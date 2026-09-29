import 'package:di_cqur/core/helper/biometric_helper.dart';
import 'package:di_cqur/core/router/route_names.dart';
import 'package:di_cqur/core/services/sim_sms_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/theme_mapper.dart';
import 'package:di_cqur/data/models/sim_info_model.dart';
import 'package:di_cqur/screens/auth/repositories/auth_db_service.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';
import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';
import 'package:di_cqur/screens/settings/cubits/theme_cubit.dart';
import 'package:di_cqur/screens/settings/widgets/site_settings/sim_selection_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shimmer/shimmer.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool _isBiometricEnable = false;
  List<SimInfoModel> _simData = [];
  String? _storedPasscode;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _checkPermission();

    try {
      final user = await sl<UserRepository>().getFirstUser();
      final int userId = int.tryParse(user?.id.toString() ?? '0') ?? 0;

      if (mounted) {
        context.read<SimDetailCubit>().loadByUser(userId);
      }

      _storedPasscode = await AuthDbService.getStoredPasscode();
      _isBiometricEnable = await AuthDbService.isBiometricEnabled();

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('[Settings] Error during initialization: $e');
    }
  }

  Future<void> _checkPermission() async {
    try {
      final smsGranted = await Permission.sms.isGranted;
      final phoneGranted = await Permission.phone.isGranted;

      if (smsGranted && phoneGranted) {
        await _loadSimData();
      } else {
        final statuses = await [Permission.sms, Permission.phone].request();
        if (statuses[Permission.sms]?.isGranted == true &&
            statuses[Permission.phone]?.isGranted == true) {
          await _loadSimData();
        }
      }
    } catch (e) {
      debugPrint('[Settings] Permission check failed: $e');
    }
  }

  Future<void> _loadSimData() async {
    try {
      final list = await SimSmsService.getSimList();
      if (mounted) {
        setState(() {
          _simData = list;
        });
      }
    } catch (e) {
      debugPrint('[Settings] Failed to fetch SIM list: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final themeMode = context.watch<ThemeCubit>().state;
    final isThemeDark = themeMode == ThemeMode.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
            _buildSectionHeader('Site Management', colors),
            _buildGroupCard(
              colors: colors,
              children: [_buildSiteSettingsTile(), _buildDisabledDevicesTile()],
            ),

            _buildSectionHeader('Account & Activity', colors),
            _buildGroupCard(
              colors: colors,
              children: [_buildUpdateUserTile(), _buildCommandLogTile()],
            ),

            _buildSectionHeader('Security', colors),
            _buildGroupCard(colors: colors, children: [_buildBiometricTile()]),

            _buildSectionHeader('Preferences', colors),
            _buildGroupCard(
              colors: colors,
              children: [
                _buildThemeTile(
                  isThemeDark: isThemeDark,
                  currentMode: themeMode,
                ),
                _buildSimTile(),
              ],
            ),

            _buildSectionHeader('About', colors),
            _buildGroupCard(
              colors: colors,
              children: [_buildAppVersionTile(), _buildLogoutTile()],
            ),

            120.verticalSpace,
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, ColorScheme colors) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 8, top: 15),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: colors.onSurfaceVariant.commonOpacity(0.7),
        ),
      ),
    );
  }

  Widget _buildGroupCard({
    required ColorScheme colors,
    required List<Widget> children,
  }) {
    final List<Widget> itemsWithDividers = [];
    for (int i = 0; i < children.length; i++) {
      itemsWithDividers.add(children[i]);
      if (i < children.length - 1) {
        itemsWithDividers.add(
          Padding(
            padding: const EdgeInsets.only(left: 56),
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

  Widget _buildSiteSettingsTile() {
    return _CustomTile(
      icon: Icons.domain,
      iconColor: Colors.blue,
      title: 'Site Settings',
      subtitle: 'Ensure your site details are correct',
      onTap: () {
        HapticFeedback.selectionClick();
        context.pushNamed(AppRouteNames.deviceSettings);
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
        context.pushNamed(AppRouteNames.disabledDevices);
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
        final user = await sl<UserRepository>().getById(1);
        if (!mounted || user == null) return;
        context.pushNamed(AppRouteNames.userForm, extra: ScreenArgs(user: user));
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
        context.pushNamed(AppRouteNames.commandLogs, extra: const ScreenArgs());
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
        value: _isBiometricEnable,
        activeTrackColor: Colors.deepPurple,
        onChanged: (val) async {
          HapticFeedback.lightImpact();
          if (val) {
            if (_storedPasscode == null) {
              context.showError('Please set a passcode first');
              return;
            }
            final status = await checkBiometricStatus();
            if (!mounted) return;

            switch (status) {
              case BiometricStatus.noHardware:
                context.showError('No biometric hardware available');
                return;
              case BiometricStatus.notEnrolled:
                context.showError('No fingerprint or Face ID enrolled');
                return;
              case BiometricStatus.available:
                break;
            }
          }

          await AuthDbService.updateBiometric(val);
          if (mounted) {
            setState(() => _isBiometricEnable = val);
          }
        },
      ),
    );
  }

  Widget _buildThemeTile({
    required bool isThemeDark,
    required ThemeMode currentMode,
  }) {
    return _CustomTile(
      icon: isThemeDark ? Icons.dark_mode : Icons.light_mode,
      iconColor: isThemeDark ? Colors.indigo : Colors.amber,
      title: 'Theme Setting',
      subtitle: _resolveThemeText(currentMode),
      onTap: () async {
        HapticFeedback.selectionClick();
        final selectedTheme = await _showThemeDialog(context, currentMode);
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
              _simData,
              savedSim: savedSim,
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
      trailing: const SizedBox.shrink(),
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
        context.goNamed(AppRouteNames.splash);
      },
    );
  }

  String _resolveThemeText(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return 'Dark theme enabled';
      case ThemeMode.light:
        return 'Light theme enabled';
      case ThemeMode.system:
        return 'Using system theme';
    }
  }

  Future<AppThemeMode?> _showThemeDialog(
    BuildContext context,
    ThemeMode currentMode,
  ) {
    final currentTheme = mapToAppThemeMode(currentMode);
    return showDialog<AppThemeMode>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Select Theme',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          content: RadioGroup<AppThemeMode>(
            groupValue: currentTheme,
            onChanged: (value) => Navigator.pop(ctx, value),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                RadioListTile<AppThemeMode>(
                  title: Text('System Default'),
                  value: AppThemeMode.system,
                ),
                RadioListTile<AppThemeMode>(
                  title: Text('Light'),
                  value: AppThemeMode.light,
                ),
                RadioListTile<AppThemeMode>(
                  title: Text('Dark'),
                  value: AppThemeMode.dark,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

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
                color: iconColor.commonOpacity(0.12),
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
                color: colors.onSurfaceVariant.commonOpacity(0.5),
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
      baseColor: colors.surfaceContainerHighest,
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
