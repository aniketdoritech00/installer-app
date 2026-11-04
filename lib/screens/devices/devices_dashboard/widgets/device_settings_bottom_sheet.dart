import 'package:di_cqur/core/services/sim_sms_service.dart';
import 'package:di_cqur/core/utils/app_biometric_popup.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/theme_mapper.dart';
import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';
import 'package:di_cqur/screens/settings/cubits/theme_cubit.dart';
import 'package:di_cqur/screens/settings/widgets/site_settings/sim_selection_sheet.dart';

/// Entry point to display the Device Settings bottom sheet.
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

/// Main container widget for the Device Settings bottom sheet content.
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
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..forward();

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

  Future<void> _handleThemeSelection(BuildContext context) async {
    final themeCubit = context.read<ThemeCubit>();
    final currentMode = themeCubit.state;
    final currentThemeMode = mapToAppThemeMode(currentMode);

    final selectedTheme = await showDialog<AppThemeMode>(
      context: context,
      builder: (ctx) =>
          _ThemeSelectionDialog(currentThemeMode: currentThemeMode),
    );

    if (selectedTheme != null && context.mounted) {
      await themeCubit.setTheme(selectedTheme);
    }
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
          'Configure app theme, biometric security & default SMS transmission preferences',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant.commonOpacity(0.85),
            height: 1.35,
          ),
        ),
        18.verticalSpace,
        _QuickStatusBar(isBiometricEnabled: widget.isBiometricEnabled),
        20.verticalSpace,
        _AnimatedTileWrapper(
          animationController: _animController,
          index: 0,
          child: _buildThemeTile(context, colors),
        ),
        12.verticalSpace,
        _AnimatedTileWrapper(
          animationController: _animController,
          index: 1,
          child: _buildBiometricTile(colors),
        ),
        12.verticalSpace,
        _AnimatedTileWrapper(
          animationController: _animController,
          index: 2,
          child: _buildSimTile(colors),
        ),
        16.verticalSpace,
      ],
    );
  }

  Widget _buildThemeTile(BuildContext context, ColorScheme colors) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        final isDark = themeMode == ThemeMode.dark;
        final String themeSubtitle = isDark
            ? 'Dark theme active'
            : (themeMode == ThemeMode.light
                  ? 'Light theme active'
                  : 'Using system default theme');

        final IconData themeIcon = themeMode == ThemeMode.system
            ? Icons.brightness_auto_rounded
            : (isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded);

        final Color themeColor = isDark
            ? Colors.indigo
            : (themeMode == ThemeMode.light
                  ? Colors.amber.shade700
                  : colors.primary);

        final String badgeText = themeMode == ThemeMode.system
            ? 'SYSTEM'
            : (isDark ? 'DARK' : 'LIGHT');

        return _AnimatedSettingsTile(
          icon: themeIcon,
          badgeColor: themeColor,
          title: 'App Theme Setting',
          subtitle: themeSubtitle,
          badgeText: badgeText,
          isActive: true,
          onTap: () => _handleThemeSelection(context),
        );
      },
    );
  }

  Widget _buildBiometricTile(ColorScheme colors) {
    return _AnimatedSettingsTile(
      icon: Icons.fingerprint_rounded,
      badgeColor: colors.primary,
      title: 'Biometric Security',
      subtitle: widget.isBiometricEnabled
          ? 'Fingerprint & Face ID active'
          : 'Fingerprint & Face ID disabled',
      badgeText: widget.isBiometricEnabled ? 'ACTIVE' : 'OFF',
      isActive: widget.isBiometricEnabled,
      onTap: () => _handleBiometric(context),
    );
  }

  Widget _buildSimTile(ColorScheme colors) {
    return BlocBuilder<SimDetailCubit, SimDetailState>(
      builder: (context, state) {
        final savedSim = state is SimDetailLoaded ? state.sims : null;
        final simSubtitle = savedSim != null && savedSim.carrier.isNotEmpty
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
    );
  }
}

/// Horizontal quick status bar displaying Biometric, SIM, and Theme states.
class _QuickStatusBar extends StatelessWidget {
  final bool isBiometricEnabled;

  const _QuickStatusBar({required this.isBiometricEnabled});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CommonContainer(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: colors.primaryContainer.commonOpacity(0.18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primary.commonOpacity(0.18), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: _StatusItem(
              icon: isBiometricEnabled
                  ? Icons.check_circle_rounded
                  : Icons.shield_outlined,
              iconColor: isBiometricEnabled
                  ? Colors.green.shade600
                  : colors.onSurfaceVariant,
              label: isBiometricEnabled ? 'Biometric: On' : 'Biometric: Off',
            ),
          ),
          5.horizontalSpace,
          _VerticalDivider(color: colors.outlineVariant.commonOpacity(0.5)),
          5.horizontalSpace,
          Expanded(
            child: BlocBuilder<SimDetailCubit, SimDetailState>(
              builder: (context, state) {
                final savedSim = state is SimDetailLoaded ? state.sims : null;
                final carrierName = savedSim?.carrier ?? 'No SIM';

                return _StatusItem(
                  icon: Icons.cell_tower_rounded,
                  iconColor: savedSim != null
                      ? colors.primary
                      : colors.onSurfaceVariant,
                  label: 'SIM: $carrierName',
                );
              },
            ),
          ),
          5.horizontalSpace,
          _VerticalDivider(color: colors.outlineVariant.commonOpacity(0.5)),
          5.horizontalSpace,
          Expanded(
            child: BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, themeMode) {
                final isDark = themeMode == ThemeMode.dark;
                final themeLabel = themeMode == ThemeMode.system
                    ? 'System'
                    : (isDark ? 'Dark' : 'Light');

                return _StatusItem(
                  icon: themeMode == ThemeMode.system
                      ? Icons.brightness_auto_rounded
                      : (isDark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded),
                  iconColor: isDark ? Colors.indigo : Colors.amber.shade700,
                  label: 'Theme: $themeLabel',
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Individual status indicator item.
class _StatusItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;

  const _StatusItem({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        Icon(icon, size: 16, color: iconColor),
        5.horizontalSpace,
        Expanded(
          child: MarqueeTextView(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// Simple vertical divider line widget.
class _VerticalDivider extends StatelessWidget {
  final Color color;

  const _VerticalDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return CommonContainer(height: 16, width: 1, color: color);
  }
}

/// Slide and fade animation wrapper for list tiles.
class _AnimatedTileWrapper extends StatelessWidget {
  final AnimationController animationController;
  final int index;
  final Widget child;

  const _AnimatedTileWrapper({
    required this.animationController,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final animation = CurvedAnimation(
      parent: animationController,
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

/// Reusable interactive settings tile with press scaling animation.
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
      child: CommonContainer(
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
                  CommonContainer(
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
                  10.horizontalSpace,
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MarqueeTextView(
                          widget.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: colors.onSurface,
                            letterSpacing: -0.2,
                          ),
                        ),
                        MarqueeTextView(
                          widget.subtitle,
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
                    CommonContainer(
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
                    child: CommonContainer(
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

/// Theme selection dialog widget.
class _ThemeSelectionDialog extends StatelessWidget {
  final AppThemeMode currentThemeMode;

  const _ThemeSelectionDialog({required this.currentThemeMode});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          CommonContainer(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colors.primary.commonOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.palette_rounded, color: colors.primary, size: 22),
          ),
          12.horizontalSpace,
          const Text(
            'Select Theme',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ],
      ),
      content: RadioGroup<AppThemeMode>(
        groupValue: currentThemeMode,
        onChanged: (mode) {
          if (mode != null) Navigator.pop(context, mode);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ThemeOptionTile(
              title: 'System Default',
              subtitle: 'Follow system appearance',
              icon: Icons.brightness_auto_rounded,
              value: AppThemeMode.system,
              isSelected: currentThemeMode == AppThemeMode.system,
              onSelected: (mode) => Navigator.pop(context, mode),
            ),
            8.verticalSpace,
            _ThemeOptionTile(
              title: 'Light Theme',
              subtitle: 'Bright & clean layout',
              icon: Icons.light_mode_rounded,
              value: AppThemeMode.light,
              isSelected: currentThemeMode == AppThemeMode.light,
              onSelected: (mode) => Navigator.pop(context, mode),
            ),
            8.verticalSpace,
            _ThemeOptionTile(
              title: 'Dark Theme',
              subtitle: 'Easy on the eyes in low light',
              icon: Icons.dark_mode_rounded,
              value: AppThemeMode.dark,
              isSelected: currentThemeMode == AppThemeMode.dark,
              onSelected: (mode) => Navigator.pop(context, mode),
            ),
          ],
        ),
      ),
    );
  }
}

/// Theme option row item within the selection dialog.
class _ThemeOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final AppThemeMode value;
  final bool isSelected;
  final ValueChanged<AppThemeMode> onSelected;

  const _ThemeOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onSelected(value),
        borderRadius: BorderRadius.circular(14),
        child: CommonContainer(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? colors.primary.commonOpacity(0.1)
                : colors.surfaceContainerHighest.commonOpacity(0.3),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? colors.primary.commonOpacity(0.4)
                  : colors.outlineVariant.commonOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ? colors.primary : colors.onSurfaceVariant,
                size: 20,
              ),
              10.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: colors.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Radio<AppThemeMode>(value: value),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated settings header icon with pulsing halo and rotating ring.
class _AnimatedSettingsHeaderIcon extends StatefulWidget {
  const _AnimatedSettingsHeaderIcon();

  @override
  State<_AnimatedSettingsHeaderIcon> createState() =>
      __AnimatedSettingsHeaderIconState();
}

class __AnimatedSettingsHeaderIconState
    extends State<_AnimatedSettingsHeaderIcon>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _rotateController;
  late final Animation<double> _pulseAnimation;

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
          child: CommonContainer(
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
          child: CommonContainer(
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
        CommonContainer(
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
