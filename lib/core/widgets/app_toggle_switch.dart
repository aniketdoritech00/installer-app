import 'package:material_ui/material_ui.dart';
import 'package:di_cqur/core/widgets/common_container.dart';
import 'package:flutter/services.dart';
import 'package:di_cqur/core/utils/extensions.dart';

/// A modern, smoothly animated ON/OFF toggle switch designed for DI-CQUR.
///
/// Features:
/// - Smooth spring physics (`Curves.easeOutBack`) knob sliding.
/// - Vibrant theme-aware gradient and glow shadow when active.
/// - Crisp micro-icon transitions (scale transition checkmark vs subtle dot).
/// - Haptic feedback on tap.
/// - Fully customizable colors, dimensions, and optional custom thumb icons.
class AppToggleSwitch extends StatelessWidget {
  /// Whether the switch is checked/on.
  final bool value;

  /// Callback when the toggle state is changed. If null or [isDisabled] is true, the switch is disabled.
  final ValueChanged<bool>? onChanged;

  /// Whether the switch is disabled.
  final bool isDisabled;

  /// The active primary background color (or start of gradient). Defaults to `theme.colorScheme.primary`.
  final Color? activeColor;

  /// Active gradient end color. If null, a tinted lighter primary is computed.
  final Color? activeTrackEndColor;

  /// Inactive background color. Defaults to theme outline/container tint.
  final Color? inactiveColor;

  /// Knob (thumb) color. Defaults to white (or theme surface in dark mode when off).
  final Color? thumbColor;

  /// Width of the switch track. Default is 52.0.
  final double width;

  /// Height of the switch track. Default is 30.0.
  final double height;

  /// Custom icon inside the thumb when active (defaults to check icon).
  final Widget? activeThumbIcon;

  /// Custom icon inside the thumb when inactive (defaults to small subtle dot).
  final Widget? inactiveThumbIcon;

  /// Whether to show thumb micro-icons (defaults to true).
  final bool showThumbIcon;

  /// Whether to emit haptic feedback on tap (defaults to true).
  final bool enableFeedback;

  const AppToggleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.isDisabled = false,
    this.activeColor,
    this.activeTrackEndColor,
    this.inactiveColor,
    this.thumbColor,
    this.width = 52.0,
    this.height = 30.0,
    this.activeThumbIcon,
    this.inactiveThumbIcon,
    this.showThumbIcon = true,
    this.enableFeedback = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;

    final effectiveActiveColor = activeColor ?? cs.primary;
    final effectiveActiveEnd = activeTrackEndColor ??
        (Color.lerp(effectiveActiveColor, cs.primaryContainer, 0.35) ??
            effectiveActiveColor);

    final effectiveInactiveColor = inactiveColor ??
        (isDark
            ? cs.surfaceContainerHighest.commonOpacity(0.55)
            : cs.outlineVariant.commonOpacity(0.35));

    final bool interactive = !isDisabled && onChanged != null;
    final double thumbSize = height - 6.0;

    return Semantics(
      toggled: value,
      enabled: interactive,
      child: GestureDetector(
        onTap: interactive
            ? () {
                if (enableFeedback) {
                  HapticFeedback.lightImpact();
                }
                onChanged!(!value);
              }
            : null,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: isDisabled ? 0.45 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOutCubic,
            width: width,
            height: height,
            padding: const EdgeInsets.all(3.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(height / 2),
              gradient: value
                  ? LinearGradient(
                      colors: [effectiveActiveColor, effectiveActiveEnd],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: value ? null : effectiveInactiveColor,
              border: Border.all(
                color: value
                    ? effectiveActiveColor.commonOpacity(0.35)
                    : cs.outlineVariant.commonOpacity(0.30),
                width: 1.0,
              ),
              boxShadow: [
                if (value && interactive)
                  BoxShadow(
                    color: effectiveActiveColor.commonOpacity(0.32),
                    blurRadius: 10,
                    spreadRadius: 0.5,
                    offset: const Offset(0, 3),
                  ),
              ],
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: thumbSize,
                height: thumbSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: thumbColor ??
                      (isDark
                          ? (value ? Colors.white : cs.surface)
                          : Colors.white),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.commonOpacity(0.18),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: showThumbIcon
                      ? AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          transitionBuilder: (child, animation) {
                            return ScaleTransition(
                              scale: animation,
                              child: child,
                            );
                          },
                          child: value
                              ? (activeThumbIcon ??
                                  Icon(
                                    Icons.check_rounded,
                                    key: const ValueKey('app_toggle_on'),
                                    size: thumbSize * 0.58,
                                    color: effectiveActiveColor,
                                  ))
                              : (inactiveThumbIcon ??
                                  CommonContainer(
                                    key: const ValueKey('app_toggle_off'),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: cs.onSurfaceVariant
                                          .commonOpacity(0.45),
                                    ),
                                  )),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
