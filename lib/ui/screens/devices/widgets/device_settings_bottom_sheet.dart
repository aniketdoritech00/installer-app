import 'package:di_cqur/cubits/sim_detail/sim_detail_cubit.dart';
import 'package:di_cqur/service/sim_sms_service.dart';
import 'package:di_cqur/utils/app_biometric_popup.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/widget/site_settings/sim_selection_sheet.dart';

Future<void> showDeviceSettingsBottomSheet({
  required BuildContext context,
  required bool isBiometricEnabled,
  required ValueChanged<bool> onBiometricChanged,
}) async {
  await showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      return DeviceSettingsContent(
        isBiometricEnabled: isBiometricEnabled,
        onBiometricChanged: onBiometricChanged,
      );
    },
  );
}

class DeviceSettingsContent extends StatefulWidget {
  final bool isBiometricEnabled;
  final ValueChanged<bool> onBiometricChanged;

  const DeviceSettingsContent({
    super.key,
    required this.isBiometricEnabled,
    required this.onBiometricChanged,
  });

  @override
  State<DeviceSettingsContent> createState() => _DeviceSettingsContentState();
}

class _DeviceSettingsContentState extends State<DeviceSettingsContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _animController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final simCubit = context.read<SimDetailCubit>();
        if (simCubit.state is! SimDetailLoaded) {
          simCubit.loadByUser(1);
        }
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleSimSelection(BuildContext context) async {
    Navigator.pop(context);

    final simCubit = context.read<SimDetailCubit>();
    if (simCubit.state is! SimDetailLoaded) {
      await simCubit.loadByUser(1);
    }

    final simData = await SimSmsService.getSimList();
    if (!context.mounted) return;

    final state = simCubit.state;
    final savedSim = state is SimDetailLoaded ? state.sims : null;

    await openSimSheet(
      context,
      simData,
      savedSim: savedSim,
      isInitial: false,
    );
  }

  Future<void> _handleBiometric(BuildContext context) async {
    Navigator.pop(context);

    await showBiometricSettings(
      context: context,
      isBiometricEnabled: widget.isBiometricEnabled,
      onBiometricChanged: widget.onBiometricChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle Bar
          Container(
            width: 50,
            height: 5,
            decoration: BoxDecoration(
              color: colors.outlineVariant,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          12.verticalSpace,

          // Main Sheet Container
          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.commonOpacity(0.18),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated Pulsing Header Icon
                  const _AnimatedSettingsHeaderIcon(),

                  20.verticalSpace,

                  // Title & Description
                  Text(
                    'Device Settings',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: colors.onSurface,
                    ),
                  ),
                  6.verticalSpace,
                  Text(
                    'Configure authentication and SIM preferences',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant.commonOpacity(0.85),
                      height: 1.4,
                    ),
                  ),

                  24.verticalSpace,

                  // Option 1: Biometric Security
                  _buildAnimatedTile(
                    index: 0,
                    child: _buildSettingsTile(
                      context: context,
                      icon: Icons.fingerprint_rounded,
                      title: 'Biometric Security',
                      subtitle: widget.isBiometricEnabled
                          ? 'Fingerprint login active'
                          : 'Fingerprint login disabled',
                      badgeText: widget.isBiometricEnabled ? 'ACTIVE' : 'OFF',
                      isActive: widget.isBiometricEnabled,
                      onTap: () => _handleBiometric(context),
                    ),
                  ),

                  12.verticalSpace,

                  // Option 2: Send SMS SIM Selection
                  _buildAnimatedTile(
                    index: 1,
                    child: BlocBuilder<SimDetailCubit, SimDetailState>(
                      builder: (context, state) {
                        final savedSim =
                            state is SimDetailLoaded ? state.sims : null;
                        final simSubtitle =
                            savedSim != null && savedSim.carrier.isNotEmpty
                                ? 'Active SIM: ${savedSim.carrier}'
                                : 'Select default SIM for sending SMS';

                        return _buildSettingsTile(
                          context: context,
                          icon: Icons.sim_card_rounded,
                          title: 'Send SMS SIM Selection',
                          subtitle: simSubtitle,
                          badgeText: savedSim != null ? 'CONFIGURED' : null,
                          isActive: savedSim != null,
                          onTap: () => _handleSimSelection(context),
                        );
                      },
                    ),
                  ),

                  16.verticalSpace,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedTile({required int index, required Widget child}) {
    final animation = CurvedAnimation(
      parent: _animController,
      curve: Interval(
        0.15 + (index * 0.25),
        1.0,
        curve: Curves.easeOutCubic,
      ),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.2),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  Widget _buildSettingsTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isActive = false,
    String? badgeText,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final tileBgColor = isActive
        ? colors.primary.commonOpacity(0.06)
        : colors.surfaceContainerHighest.commonOpacity(0.3);

    final borderColor = isActive
        ? colors.primary.commonOpacity(0.25)
        : colors.outlineVariant.commonOpacity(0.4);

    final iconBgColor = isActive
        ? colors.primary.commonOpacity(0.14)
        : colors.onSurfaceVariant.commonOpacity(0.08);

    final iconColor = isActive
        ? colors.primary
        : colors.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: tileBgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                // Clean Icon Container
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 24,
                  ),
                ),
                16.horizontalSpace,

                // Content Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          if (badgeText != null) ...[
                            8.horizontalSpace,
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? colors.primary.commonOpacity(0.12)
                                    : colors.outlineVariant.commonOpacity(0.3),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isActive
                                      ? colors.primary.commonOpacity(0.25)
                                      : colors.outlineVariant.commonOpacity(0.5),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                badgeText,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isActive
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 9.5,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      4.verticalSpace,
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                10.horizontalSpace,

                // Arrow Circle
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.commonOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurfaceVariant,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedSettingsHeaderIcon extends StatefulWidget {
  const _AnimatedSettingsHeaderIcon();

  @override
  State<_AnimatedSettingsHeaderIcon> createState() =>
      __AnimatedSettingsHeaderIconState();
}

class __AnimatedSettingsHeaderIconState
    extends State<_AnimatedSettingsHeaderIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      alignment: Alignment.center,
      children: [
        ScaleTransition(
          scale: _pulseAnimation,
          child: Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: colors.primary.commonOpacity(0.1),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: colors.primary.commonOpacity(0.15),
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.primary.commonOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: Icon(
            Icons.settings_rounded,
            size: 30,
            color: colors.primary,
          ),
        ),
      ],
    );
  }
}
