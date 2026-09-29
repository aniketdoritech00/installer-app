import 'package:di_cqur/core/services/sim_sms_service.dart';
import 'package:di_cqur/core/utils/app_biometric_popup.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';
import 'package:di_cqur/screens/settings/widgets/site_settings/sim_selection_sheet.dart';

Future<void> showDeviceSettingsBottomSheet({
  required BuildContext context,
  required bool isBiometricEnabled,
  required ValueChanged<bool> onBiometricChanged,
}) async {
  await CustomBottomSheet.show(
    context: context,
    child: DeviceSettingsContent(
      isBiometricEnabled: isBiometricEnabled,
      onBiometricChanged: onBiometricChanged,
    ),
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
      duration: const Duration(milliseconds: 550),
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

    await openSimSheet(context, simData, savedSim: savedSim, isInitial: false);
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _AnimatedSettingsHeaderIcon(),
        16.verticalSpace,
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
          'Configure biometric security & default SMS transmission preferences',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant.commonOpacity(0.85),
            height: 1.35,
          ),
        ),
        18.verticalSpace,
        _buildQuickStatusBar(colors),
        20.verticalSpace,
        _buildAnimatedTile(
          index: 0,
          child: _AnimatedSettingsTile(
            icon: Icons.fingerprint_rounded,
            badgeColor: colors.primary,
            title: 'Biometric Security',
            subtitle: widget.isBiometricEnabled
                ? 'Fingerprint & Face ID active'
                : 'Fingerprint & Face ID disabled',
            badgeText: widget.isBiometricEnabled ? 'ACTIVE' : 'OFF',
            isActive: widget.isBiometricEnabled,
            onTap: () => _handleBiometric(context),
          ),
        ),
        12.verticalSpace,
        _buildAnimatedTile(
          index: 1,
          child: BlocBuilder<SimDetailCubit, SimDetailState>(
            builder: (context, state) {
              final savedSim = state is SimDetailLoaded ? state.sims : null;
              final simSubtitle =
                  savedSim != null && savedSim.carrier.isNotEmpty
                  ? 'Active SIM: ${savedSim.carrier}'
                  : 'Select default SIM for SMS';

              return _AnimatedSettingsTile(
                icon: Icons.sim_card_rounded,
                badgeColor: colors.secondary,
                title: 'Send SMS SIM Selection',
                subtitle: simSubtitle,
                badgeText: savedSim != null ? 'CONFIGURED' : 'NOT SET',
                isActive: savedSim != null,
                onTap: () => _handleSimSelection(context),
              );
            },
          ),
        ),
        16.verticalSpace,
      ],
    );
  }

  Widget _buildQuickStatusBar(ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.primaryContainer.commonOpacity(0.18),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.primary.commonOpacity(0.18), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Row(
            children: [
              Icon(
                widget.isBiometricEnabled
                    ? Icons.check_circle_rounded
                    : Icons.shield_outlined,
                size: 17,
                color: widget.isBiometricEnabled
                    ? Colors.green.shade600
                    : colors.onSurfaceVariant,
              ),
              7.horizontalSpace,
              Text(
                widget.isBiometricEnabled
                    ? 'Biometric: Active'
                    : 'Biometric: Off',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
          Container(
            height: 16,
            width: 1,
            color: colors.outlineVariant.commonOpacity(0.5),
          ),
          BlocBuilder<SimDetailCubit, SimDetailState>(
            builder: (context, state) {
              final savedSim = state is SimDetailLoaded ? state.sims : null;
              final carrierName = savedSim?.carrier ?? 'No SIM';

              return Row(
                children: [
                  Icon(
                    Icons.cell_tower_rounded,
                    size: 17,
                    color: savedSim != null
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                  7.horizontalSpace,
                  Text(
                    'SIM: $carrierName',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedTile({required int index, required Widget child}) {
    final animation = CurvedAnimation(
      parent: _animController,
      curve: Interval(0.1 + (index * 0.2), 1.0, curve: Curves.easeOutBack),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.25),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(opacity: animation, child: child),
    );
  }
}

class _AnimatedSettingsTile extends StatefulWidget {
  final IconData icon;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isActive;
  final String? badgeText;

  const _AnimatedSettingsTile({
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isActive = false,
    this.badgeText,
  });

  @override
  State<_AnimatedSettingsTile> createState() => _AnimatedSettingsTileState();
}

class _AnimatedSettingsTileState extends State<_AnimatedSettingsTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final tileBgColor = widget.isActive
        ? colors.primary.commonOpacity(0.06)
        : colors.surfaceContainerHighest.commonOpacity(0.35);

    final borderColor = widget.isActive
        ? colors.primary.commonOpacity(0.32)
        : colors.outlineVariant.commonOpacity(0.35);

    return AnimatedScale(
      scale: _isPressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeInOut,
      child: Container(
        height: 76,
        decoration: BoxDecoration(
          color: tileBgColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.commonOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) => setState(() => _isPressed = false),
            onTapCancel: () => setState(() => _isPressed = false),
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onTap();
            },
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: widget.badgeColor.commonOpacity(0.14),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      widget.icon,
                      color: widget.badgeColor,
                      size: 23,
                    ),
                  ),
                  14.horizontalSpace,
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: colors.onSurface,
                            letterSpacing: -0.2,
                          ),
                        ),
                        3.verticalSpace,
                        Text(
                          widget.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.badgeText != null) ...[
                    8.horizontalSpace,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: widget.badgeColor.commonOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: widget.badgeColor.commonOpacity(0.25),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        widget.badgeText!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: widget.badgeColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 9.5,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                  10.horizontalSpace,
                  AnimatedSlide(
                    offset: Offset(_isPressed ? 0.15 : 0.0, 0.0),
                    duration: const Duration(milliseconds: 120),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest.commonOpacity(
                          0.6,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: colors.onSurfaceVariant,
                        size: 13,
                      ),
                    ),
                  ),
                ],
              ),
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
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.14).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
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
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  colors.primary.commonOpacity(0.2),
                  colors.primary.commonOpacity(0.0),
                ],
              ),
              shape: BoxShape.circle,
            ),
          ),
        ),
        RotationTransition(
          turns: _rotateController,
          child: Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: colors.primary.commonOpacity(0.25),
                width: 1.5,
              ),
            ),
          ),
        ),
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: colors.primaryContainer.commonOpacity(0.35),
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.primary.commonOpacity(0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.primary.commonOpacity(0.12),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(Icons.tune_rounded, size: 28, color: colors.primary),
        ),
      ],
    );
  }
}
