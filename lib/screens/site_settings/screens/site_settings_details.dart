import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/site_settings/site_settings_presentation.dart';

class SiteSettingsDetails extends StatelessWidget {
  final ScreenArgs args;

  SiteSettingsDetails({super.key, ScreenArgs? args, SiteMasterModel? site})
    : args = args ?? ScreenArgs(site: site);

  SiteMasterModel get site => args.effectiveSite;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<SiteSettingsCubit>()..loadSite(site),
      child: _SiteSettingsDetailsBody(initialSite: site),
    );
  }
}

class _SiteSettingsDetailsBody extends StatefulWidget {
  final SiteMasterModel initialSite;

  const _SiteSettingsDetailsBody({required this.initialSite});

  @override
  State<_SiteSettingsDetailsBody> createState() =>
      __SiteSettingsDetailsBodyState();
}

class __SiteSettingsDetailsBodyState extends State<_SiteSettingsDetailsBody>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialLoad();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [SiteSettingsDetails] Resumed - Refreshing status");
      _initialLoad();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _initialLoad() async {
    await AppPreferences.reload();
    if (!mounted) return;
    context.read<ControlCubit>().loadStatus(
      phoneNo: widget.initialSite.simNumber,
    );
    context.read<SiteSettingsCubit>().loadSite(widget.initialSite);
  }

  Future<void> _handleAuthenticationSuccess(
    BuildContext context,
    bool value,
  ) async {
    Navigator.pop(context);
    HapticFeedback.selectionClick();
    context.read<ControlCubit>().hooterOnOff(
      widget.initialSite.simNumber,
      value,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return CustomScaffold(
      title: 'Site Settings',
      body: BlocBuilder<SiteSettingsCubit, SiteSettingsState>(
        builder: (context, state) {
          final currentSite = state.site ?? widget.initialSite;
          final cubit = context.read<SiteSettingsCubit>();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              if (!AppSingleton.isFireGuard) ...[
                SliverToBoxAdapter(child: 10.verticalSpace),
                SliverToBoxAdapter(
                  child: _buildSystemControls(context, colors, currentSite),
                ),
              ],
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 32),
                sliver: SliverGrid(
                  delegate: SliverChildListDelegate(
                    _buildSettingsCards(context, cubit, isDark),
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
          );
        },
      ),
    );
  }

  Widget _buildSystemControls(
    BuildContext context,
    ColorScheme colors,
    SiteMasterModel site,
  ) {
    return BlocBuilder<CommandCubit, CommandState>(
      builder: (context, commandState) {
        final activeCommand = commandState.activeCommand;
        final bool isCommandActive =
            commandState.isLoading ||
            (activeCommand != null &&
                (activeCommand.status == CommandStatus.waiting ||
                    activeCommand.status == CommandStatus.queued));

        return BlocBuilder<ControlCubit, ControlState>(
          builder: (context, state) {
            final cleanedIncoming = AppPreferences.normalizePhone(
              state.lastUpdatedPhone ?? '',
            );
            final cleanedCurrent = AppPreferences.normalizePhone(site.simNumber);

            final isForCurrentSite = cleanedIncoming == cleanedCurrent;
            final isSilent = isForCurrentSite ? state.isHooterOn : false;
            final isLoading = isForCurrentSite && state.isSilentLoading;
            final isDisabled = isLoading || isCommandActive;

            return CommonContainer(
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
                      context: context,
                      title: 'Silent Mode',
                      subtitle: isSilent
                          ? 'Silent mode enabled'
                          : 'Silent mode Disabled',
                      icon: isSilent
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      iconColor:
                          isSilent ? Colors.orange : colors.onSurfaceVariant,
                      value: isSilent,
                      isLoading: isLoading,
                      isDisabled: isDisabled,
                      onChanged: (value) {
                        if (isDisabled) return;
                        context.pushNamed(
                          AppRouteNames.authGateway,
                          extra: () {
                            _handleAuthenticationSuccess(context, value);
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSwitchTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool value,
    required bool isLoading,
    bool isDisabled = false,
    required ValueChanged<bool> onChanged,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: (isDisabled || isLoading) ? null : () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Opacity(
            opacity: isDisabled ? 0.6 : 1.0,
            child: Row(
              children: [
                CommonContainer(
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
                  AppToggleSwitch(
                    value: value,
                    isDisabled: isDisabled || isLoading,
                    onChanged: onChanged,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSettingsCards(
    BuildContext context,
    SiteSettingsCubit cubit,
    bool isDark,
  ) {
    return [
      if (!AppUtils.isUser)
        SiteSettingsCard(
          icon: Icons.sensors_rounded,
          title: 'Zone Settings',
          subtitle: 'Configure details',
          accentColor: const Color(0xFF6366F1),
          onTap: () => cubit.openZoneSettings(context),
        ),
      SiteSettingsCard(
        icon: Icons.people_alt_rounded,
        title: 'Panel Users',
        subtitle: 'Manage access',
        accentColor: const Color(0xFF14B8A6),
        onTap: () => cubit.openPanelUsers(context),
      ),
      if (!AppUtils.isUser)
        SiteSettingsCard(
          icon: Icons.shield_rounded,
          title: 'Protection',
          subtitle: 'Change mode',
          accentColor: const Color(0xFF3B82F6),
          onTap: () => cubit.openProtectionMode(context),
        ),
      SiteSettingsCard(
        icon: Icons.lock_reset_rounded,
        title: 'Passcode',
        subtitle: 'Update 4-digit PIN',
        accentColor: const Color(0xFFF59E0B),
        onTap: () => cubit.openChangePasscode(context),
      ),
      if (!AppUtils.isUser)
        SiteSettingsCard(
          icon: Icons.toggle_on_rounded,
          title: 'Switches',
          subtitle: 'Control states',
          accentColor: const Color(0xFF10B981),
          onTap: () => cubit.openSwitchControl(context),
        ),
      SiteSettingsCard(
        icon: Icons.sync_rounded,
        title: 'Sync Time',
        subtitle: 'System clock',
        accentColor: const Color(0xFF06B6D4),
        onTap: () => cubit.openSyncTime(context),
      ),
      if (!AppUtils.isUser)
        SiteSettingsCard(
          icon: Icons.alarm_rounded,
          title: 'Alarm Time',
          subtitle: 'Siren schedule',
          accentColor: const Color(0xFFEF4444),
          onTap: () => cubit.openAlarmTime(context),
        ),
      SiteSettingsCard(
        icon: Icons.dialpad_rounded,
        title: 'Dial Settings',
        subtitle: 'Call preferences',
        accentColor: const Color(0xFF8B5CF6),
        onTap: () => cubit.openDialSettings(context),
      ),
      if (!AppSingleton.isFireGuard)
        SiteSettingsCard(
          icon: Icons.timer_outlined,
          title: 'Entry / Exit',
          subtitle: 'Delay parameters',
          accentColor: const Color(0xFFEC4899),
          onTap: () => cubit.openDelaySettings(context),
        ),
      SiteSettingsCard(
        icon: Icons.receipt_long_rounded,
        title: 'RP LOG',
        subtitle: 'Device logs',
        accentColor: const Color(0xFF4F46E5),
        onTap: () => cubit.openRPLogs(context),
      ),
    ];
  }
}
