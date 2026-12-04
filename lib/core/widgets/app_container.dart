import 'dart:ui';
import 'package:di_cqur/core/widgets/common_container.dart';

import 'package:material_ui/material_ui.dart';

enum AppContainerVariant { tinted, glass, filled }

enum AppContainerRadius { small, medium, large, pill }

class AppContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final AppContainerVariant variant;
  final AppContainerRadius radius;
  final double? width;
  final double? height;
  final bool blur;
  final double blurSigma;
  final bool border;
  final double borderWidth;
  final bool shadow;
  final double shadowBlur;
  final double shadowOpacity;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final Clip clipBehavior;

  const AppContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color,
    this.variant = AppContainerVariant.tinted,
    this.radius = AppContainerRadius.medium,
    this.width,
    this.height,
    this.blur = true,
    this.blurSigma = 14,
    this.border = true,
    this.borderWidth = 1,
    this.shadow = true,
    this.shadowBlur = 16,
    this.shadowOpacity = 0.10,
    this.gradient,
    this.onTap,
    this.clipBehavior = Clip.antiAlias,
  });

  double get _radius {
    switch (radius) {
      case AppContainerRadius.small:
        return 12;
      case AppContainerRadius.medium:
        return 18;
      case AppContainerRadius.large:
        return 24;
      case AppContainerRadius.pill:
        return 999;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final tint = color ?? cs.primary;

    final borderColor = Colors.white.withValues(alpha: isDark ? 0.16 : 0.70);

    final List<Color> defaultGradient;

    switch (variant) {
      case AppContainerVariant.tinted:
        defaultGradient = [
          tint.withValues(alpha: isDark ? 0.22 : 0.12),
          tint.withValues(alpha: isDark ? 0.10 : 0.05),
        ];
        break;

      case AppContainerVariant.glass:
        defaultGradient = [
          Colors.white.withValues(alpha: isDark ? 0.14 : 0.55),
          Colors.white.withValues(alpha: isDark ? 0.05 : 0.20),
        ];
        break;

      case AppContainerVariant.filled:
        defaultGradient = [
          tint.withValues(alpha: 0.95),
          tint.withValues(alpha: 0.75),
        ];
        break;
    }

    final content = CommonContainer(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        gradient:
            gradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: defaultGradient,
            ),
        borderRadius: BorderRadius.circular(_radius),
        border: border
            ? Border.all(color: borderColor, width: borderWidth)
            : null,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: shadowOpacity),
                  blurRadius: shadowBlur,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: child,
    );

    final glass = ClipRRect(
      borderRadius: BorderRadius.circular(_radius),
      clipBehavior: clipBehavior,
      child: Stack(
        children: [
          if (blur)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: const SizedBox.expand(),
              ),
            ),

          content,
          if (variant != AppContainerVariant.filled)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 35,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: isDark ? 0.10 : 0.35),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (onTap == null) {
      return glass;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: glass,
    );
  }
}
