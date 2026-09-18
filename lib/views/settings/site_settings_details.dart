import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/utils/short_popup.dart';
import 'package:di_cqur/views/auth_gateway.dart';
import 'package:di_cqur/views/settings/set_alarm_time.dart';
import 'package:di_cqur/views/settings/set_delay_time.dart';
import 'package:di_cqur/ui/screens/show_panel_user/show_panel_user_list.dart';
import 'package:di_cqur/ui/screens/sync_time/sync_time_screen.dart';
import 'package:di_cqur/views/settings/zone_setting_menu.dart';
import 'package:di_cqur/ui/screens/commands/ui/command_log_screen.dart';
import 'package:di_cqur/widget/site_settings/change_passcode.dart';
import 'package:di_cqur/widget/site_settings/dial_count_setting.dart';
import 'package:di_cqur/widget/site_settings/switch_control_page.dart';
import 'change_protection_mode.dart';

class SiteSettingsDetails extends StatefulWidget {
  final SiteMasterModel site;

  const SiteSettingsDetails({super.key, required this.site});

  @override
  State<SiteSettingsDetails> createState() => _SiteSettingsDetailsState();
}

class _SiteSettingsDetailsState extends State<SiteSettingsDetails>
    with WidgetsBindingObserver {


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initialLoad();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [SiteSettingsDetails] Resumed - Refreshing status");
      initialLoad();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> initialLoad() async {
    await AppPreferences.reload();
    if (!mounted) return;
    final id = widget.site.id;
    context.read<ControlCubit>().loadStatus(phoneNo: widget.site.simNumber);

    if (id == null) {
      debugPrint("site.id is NULL");
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
      return;
    }
  }

  Future<void> _handleAuthenticationSuccess(bool value) async {
    if (!mounted) return;
    Navigator.pop(context);
    HapticFeedback.selectionClick();
    context.read<ControlCubit>().hooterOnOff(widget.site.simNumber, value);
    safePrint('arm Value => $value');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = Theme.of(context).colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return CustomScaffold(
      title: 'Site Settings',
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: 10.verticalSpace),
          SliverToBoxAdapter(
            child: _buildSystemControls(context, colors, isDark),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 32),
            sliver: SliverGrid(
              delegate: SliverChildListDelegate(
                _buildSettingsCards(context, isDark),
              ),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisExtent: 140,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemControls(
    BuildContext context,
    ColorScheme colors,
    bool isDark,
  ) {
    return BlocBuilder<ControlCubit, ControlState>(
      builder: (context, state) {
        final cleanedIncoming = AppPreferences.normalizePhone(
          state.lastUpdatedPhone ?? '',
        );
        final cleanedCurrent = AppPreferences.normalizePhone(
          widget.site.simNumber,
        );

        final isForCurrentSite = cleanedIncoming == cleanedCurrent;

        final isSilent = isForCurrentSite
            ? state.isHooterOn
            : false; // Or fetch from initial load
        final isLoading = isForCurrentSite && state.isSilentLoading;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.outlineVariant.commonOpacity(0.55),
            ),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.commonOpacity(0.04),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              children: [
                _buildSwitchTile(
                  title: 'Silent Mode',
                  subtitle: isSilent
                      ? 'Silent mode enabled'
                      : 'Silent mode Disabled',
                  icon: isSilent
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  iconColor: isSilent ? Colors.orange : colors.onSurfaceVariant,
                  value: isSilent,
                  isLoading: isLoading,
                  onChanged: (value) {
                    Navigator.push(
                      context,
                      PageTransition(
                        type: PageTransitionType.rightToLeft,
                        child: AuthGatewayScreen(
                          key: const ValueKey('authentication'),
                          onAuthSuccess: () {
                            safePrint('change value=>$value');
                            _handleAuthenticationSuccess(value);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool value,
    required bool isLoading,
    required ValueChanged<bool> onChanged,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading
            ? null
            : () {
                onChanged(!value);
              },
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
              16.horizontalSpace,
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
                    2.verticalSpace,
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
              if (isLoading)
                const SizedBox(
                  width: 48,
                  height: 24,
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else
                Switch.adaptive(
                  value: value,
                  onChanged: onChanged,
                  activeThumbColor: colors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSettingsCards(BuildContext context, bool isDark) {
    return [
      if (!AppUtils.isUser)
        _buildSettingCard(
          context,
          isDark: isDark,
          icon: Icons.sensors_rounded,
          title: 'Zone Settings',
          subtitle: 'Configure details',
          accentColor: const Color(0xFF6366F1),
          onTap: _openZoneSettings,
        ),

      _buildSettingCard(
        context,
        isDark: isDark,
        icon: Icons.people_alt_rounded,
        title: 'Panel Users',
        subtitle: 'Manage access',
        accentColor: const Color(0xFF14B8A6),
        onTap: _openPanelUsers,
      ),

      if (!AppUtils.isUser)
        _buildSettingCard(
          context,
          isDark: isDark,
          icon: Icons.dialpad_rounded,
          title: 'Dial Settings',
          subtitle: 'Call preferences',
          accentColor: const Color(0xFF8B5CF6),
          onTap: _openDialSettings,
        ),

      if (!AppUtils.isUser)
        _buildSettingCard(
          context,
          isDark: isDark,
          icon: Icons.shield_rounded,
          title: 'Protection',
          subtitle: 'Change mode',
          accentColor: const Color(0xFF3B82F6),
          onTap: _openProtectionMode,
        ),
      _buildSettingCard(
        context,
        isDark: isDark,
        icon: Icons.lock_reset_rounded,
        title: 'Passcode',
        subtitle: 'Update 4-digit PIN',
        accentColor: const Color(0xFFF59E0B),
        onTap: _openChangePasscode,
      ),

      if (!AppUtils.isUser)
        _buildSettingCard(
          context,
          isDark: isDark,
          icon: Icons.toggle_on_rounded,
          title: 'Switches',
          subtitle: 'Control states',
          accentColor: const Color(0xFF10B981),
          onTap: _openSwitchControl,
        ),
      _buildSettingCard(
        context,
        isDark: isDark,
        icon: Icons.sync_rounded,
        title: 'Sync Time',
        subtitle: 'System clock',
        accentColor: const Color(0xFF06B6D4),
        onTap: _openSyncTime,
      ),
      if (!AppUtils.isUser)
        _buildSettingCard(
          context,
          isDark: isDark,
          icon: Icons.alarm_rounded,
          title: 'Alarm Time',
          subtitle: 'Siren schedule',
          accentColor: const Color(0xFFEF4444),
          onTap: _openAlarmTime,
        ),
      _buildSettingCard(
        context,
        isDark: isDark,
        icon: Icons.timer_outlined,
        title: 'Entry / Exit',
        subtitle: 'Delay parameters',
        accentColor: const Color(0xFFEC4899),
        onTap: _openDelaySettings,
      ),
      _buildSettingCard(
        context,
        isDark: isDark,
        icon: Icons.receipt_long_rounded,
        title: 'RP LOG',
        subtitle: 'Device logs',
        accentColor: const Color(0xFF4F46E5),
        onTap: _openRPLogs,
      ),
    ];
  }

  Widget _buildSettingCard(
    BuildContext context, {
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final borderColor = isDark
        ? scheme.outlineVariant.commonOpacity(0.15)
        : scheme.outlineVariant.commonOpacity(0.4);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.commonOpacity(0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(22),
          splashColor: accentColor.commonOpacity(0.12),
          highlightColor: accentColor.commonOpacity(0.06),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: accentColor.commonOpacity(isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        color: isDark
                            ? accentColor.commonOpacity(0.9)
                            : accentColor,
                        size: 22,
                      ),
                    ),
                    Icon(
                      Icons.double_arrow_rounded,
                      size: 14,
                      color: scheme.onSurfaceVariant.commonOpacity(0.5),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        letterSpacing: -0.2,
                      ),
                    ),
                    2.verticalSpace,
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateTo(Widget page) {
    Navigator.push(
      context,
      PageTransition(type: PageTransitionType.rightToLeft, child: page),
    );
  }

  void _openZoneSettings() {
    final zoneNumber = int.tryParse(widget.site.numberOfZone);
    if (zoneNumber == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid zone number'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    _navigateTo(
      ZoneSettingsMenu(
        siteName: widget.site.siteName,
        siteId: widget.site.id!,
        phoneNo: widget.site.simNumber,
        zoneNumber: zoneNumber,
      ),
    );
  }

  void _openPanelUsers() {
    _navigateTo(
      ShowPanelUserList(
        siteName: widget.site.siteName,
        simNumber: widget.site.simNumber,
      ),
    );
  }

  void _openDialSettings() {
    _navigateTo(
      DialSettingsPage(
        siteName: widget.site.siteName,
        simNumber: widget.site.simNumber,
      ),
    );
  }

  void _openProtectionMode() {
    _navigateTo(
      ProtectionModePage(
        siteName: widget.site.siteName,
        simNumber: widget.site.simNumber,
      ),
    );
  }

  void _openChangePasscode() {
    if (widget.site.panelPin.isNotEmpty) {
      _navigateTo(
        ChangePasscodePage(
          siteName: widget.site.siteName,
          panelPin: widget.site.panelPin,
          simNumber: widget.site.simNumber,
        ),
      );
    } else {
      showCallerIdMiniPopup(context, 'Caller ID Enabled');
    }
  }

  void _openSwitchControl() {
    _navigateTo(
      AutoSwitchControlPage(
        siteName: widget.site.siteName,
        simNumber: widget.site.simNumber,
      ),
    );
  }

  void _openSyncTime() {
    _navigateTo(SyncTimeScreen(simNumber: widget.site.simNumber));
  }

  void _openAlarmTime() {
    _navigateTo(SetAlarmTimePage(simNumber: widget.site.simNumber));
  }

  void _openDelaySettings() {
    _navigateTo(SetDelayPage(simNumber: widget.site.simNumber));
  }

  void _openRPLogs() async {
    _navigateTo(CommandLogScreen(mobileNo: widget.site.simNumber));
    // await showAppConfirmationDialog(
    //   context: context,
    //   title: 'RP LOG',
    //   message: 'Coming Soon',
    //   okText: 'OKY',
    //   icon: Icons.upcoming_rounded,
    //   showCancelButton: false,
    // );
  }
}
