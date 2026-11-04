import 'dart:ui';

import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:flutter/physics.dart';

enum GlassButtonSize { small, medium, large }

enum GlassButtonVariant { tinted, glass, filled }

class GlassButton extends StatefulWidget {
  final IconData? icon;
  final String? label;
  final VoidCallback? onPressed;
  final Color? color;
  final GlassButtonSize size;
  final GlassButtonVariant variant;
  final bool iconAfterLabel;
  final bool loading;
  final bool expanded;
  final bool blur;
  final bool haptic;
  final bool shine;
  final bool animateIn;
  final String? tooltip;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  final List<BoxShadow>? boxShadow;

  const GlassButton({
    super.key,
    this.icon,
    this.label,
    this.onPressed,
    this.color,
    this.size = GlassButtonSize.medium,
    this.variant = GlassButtonVariant.tinted,
    this.iconAfterLabel = false,
    this.loading = false,
    this.expanded = false,
    this.blur = true,
    this.haptic = true,
    this.shine = true,
    this.animateIn = true,
    this.tooltip,
    this.padding,
    this.borderRadius,
    this.boxShadow,
  }) : assert(
         icon != null || label != null,
         'icon ya label me se kam se kam ek do',
       );

  const GlassButton.icon({
    super.key,
    required IconData this.icon,
    this.onPressed,
    this.color,
    this.size = GlassButtonSize.medium,
    this.variant = GlassButtonVariant.tinted,
    this.loading = false,
    this.blur = true,
    this.haptic = true,
    this.shine = true,
    this.animateIn = true,
    this.tooltip,
    this.padding,
    this.borderRadius,
    this.boxShadow,
  }) : label = null,
       iconAfterLabel = false,
       expanded = false;

  const GlassButton.text({
    super.key,
    required String this.label,
    this.onPressed,
    this.color,
    this.size = GlassButtonSize.medium,
    this.variant = GlassButtonVariant.tinted,
    this.loading = false,
    this.expanded = false,
    this.blur = true,
    this.haptic = true,
    this.shine = true,
    this.animateIn = true,
    this.padding,
    this.borderRadius,
    this.boxShadow,
  }) : icon = null,
       iconAfterLabel = false,
       tooltip = null;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton>
    with TickerProviderStateMixin {
  late final AnimationController _press;
  late final AnimationController _glow;
  late final AnimationController _shine;
  late final AnimationController _intro;

  Alignment _touch = Alignment.center;

  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 320,
    damping: 14,
  );

  bool get _enabled => widget.onPressed != null && !widget.loading;

  bool get _iconOnly => widget.label == null;

  @override
  void initState() {
    super.initState();
    _press = AnimationController.unbounded(vsync: this, value: 0);
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 450),
    );
    _shine = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      value: widget.animateIn ? 0 : 1,
    );
    if (widget.animateIn) _intro.forward();
    if (widget.shine) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _shine.forward(from: 0);
      });
    }
    if (widget.loading) _loopShine();
  }

  @override
  void didUpdateWidget(covariant GlassButton old) {
    super.didUpdateWidget(old);
    if (widget.loading && !old.loading) {
      _loopShine();
    } else if (!widget.loading && old.loading) {
      _shine.stop();
    }
  }

  void _loopShine() {
    if (!mounted || !widget.loading || !widget.shine) return;
    _shine.forward(from: 0).whenComplete(() {
      if (mounted && widget.loading) {
        Future.delayed(const Duration(milliseconds: 400), _loopShine);
      }
    });
  }

  @override
  void dispose() {
    _press.dispose();
    _glow.dispose();
    _shine.dispose();
    _intro.dispose();
    super.dispose();
  }

  void _down(TapDownDetails d) {
    if (!_enabled) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final s = box.size;
      _touch = Alignment(
        (d.localPosition.dx / s.width * 2 - 1).clamp(-1.0, 1.0),
        (d.localPosition.dy / s.height * 2 - 1).clamp(-1.0, 1.0),
      );
    }
    _press.animateTo(
      1,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
    );
    _glow.forward();
    if (widget.shine && !widget.loading) _shine.forward(from: 0);
  }

  void _release() {
    _glow.reverse();
    if (_press.value == 0) return;
    _press.animateWith(SpringSimulation(_spring, _press.value, 0, 0));
  }

  ({double h, double icon, double font, double padH, double gap}) get _m {
    switch (widget.size) {
      case GlassButtonSize.small:
        return (h: 40, icon: 18, font: 12.5, padH: 16, gap: 6);
      case GlassButtonSize.medium:
        return (h: 52, icon: 22, font: 14.5, padH: 22, gap: 8);
      case GlassButtonSize.large:
        return (h: 62, icon: 26, font: 16.5, padH: 28, gap: 10);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = widget.color ?? cs.primary;
    final m = _m;
    final filled = widget.variant == GlassButtonVariant.filled;
    final glassy = widget.variant == GlassButtonVariant.glass;
    final dim = widget.onPressed == null ? 0.5 : 1.0;

    final baseContent = filled
        ? Colors.white
        : (isDark
              ? Color.lerp(tint, Colors.white, 0.30)!
              : Color.lerp(tint, Colors.black, 0.25)!);
    final contentColor = baseContent.withValues(alpha: dim);

    final List<Color> fill =
        (filled
                ? [
                    Color.lerp(
                      tint,
                      Colors.white,
                      0.20,
                    )!.withValues(alpha: 0.95),
                    tint.withValues(alpha: 0.80),
                  ]
                : glassy
                ? [
                    Colors.white.withValues(alpha: isDark ? 0.16 : 0.50),
                    tint.withValues(alpha: isDark ? 0.10 : 0.06),
                  ]
                : [
                    tint.withValues(alpha: isDark ? 0.34 : 0.22),
                    tint.withValues(alpha: isDark ? 0.16 : 0.10),
                  ])
            .map((c) => c.withValues(alpha: c.a * dim))
            .toList();

    final borderColors = <Color>[
      Colors.white.withValues(alpha: (isDark ? 0.60 : 0.95) * dim),
      tint.withValues(alpha: (filled ? 0.25 : 0.15) * dim),
      tint.withValues(alpha: (filled ? 0.70 : 0.50) * dim),
    ];

    Widget? iconW;
    if (widget.loading) {
      iconW = AppCircularProgressIndicator(
        size: m.icon,
        strokeWidth: 2.4,
        color: contentColor,
      );
    } else if (widget.icon != null) {
      iconW = Icon(widget.icon, size: m.icon, color: contentColor);
    }

    final Widget? textW = widget.label == null
        ? null
        : Flexible(
            child: Text(
              widget.label!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: contentColor,
                fontSize: m.font,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                height: 1.1,
              ),
            ),
          );

    final children = <Widget>[];
    if (iconW != null && !widget.iconAfterLabel) children.add(iconW);
    if (iconW != null && textW != null && !widget.iconAfterLabel) {
      children.add(SizedBox(width: m.gap));
    }
    if (textW != null) children.add(textW);
    if (iconW != null && textW != null && widget.iconAfterLabel) {
      children.add(SizedBox(width: m.gap));
    }
    if (iconW != null && widget.iconAfterLabel) children.add(iconW);

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: children,
    );

    final buttonShape = widget.borderRadius != null
        ? RoundedRectangleBorder(borderRadius: widget.borderRadius!)
        : const StadiumBorder();

    final Widget clipped = ClipPath(
      clipper: ShapeBorderClipper(shape: buttonShape),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.blur)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: const SizedBox.expand(),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: fill,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: m.h * 0.5,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(
                        alpha: (filled ? 0.32 : (isDark ? 0.16 : 0.45)) * dim,
                      ),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _glow,
                builder: (_, _) {
                  final g = _glow.value.clamp(0.0, 1.0);
                  if (g == 0) return const SizedBox.shrink();
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: _touch,
                        radius: 0.95,
                        colors: [
                          Colors.white.withValues(alpha: 0.50 * g),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (widget.shine)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _shine,
                  builder: (_, _) {
                    if (!_shine.isAnimating) return const SizedBox.shrink();
                    final t = Curves.easeInOut.transform(_shine.value);
                    return LayoutBuilder(
                      builder: (_, c) {
                        final w = c.maxWidth;
                        final bandW = w * 0.45;
                        final left = -bandW + t * (w + bandW * 2);
                        return Stack(
                          children: [
                            Positioned(
                              left: left,
                              top: 0,
                              bottom: 0,
                              width: bandW,
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.skewX(-0.4),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0),
                                        Colors.white.withValues(
                                          alpha: filled ? 0.50 : 0.65,
                                        ),
                                        Colors.white.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          SizedBox(
            height: m.h,
            width: _iconOnly ? m.h : null,
            child: Padding(
              padding:
                  widget.padding ??
                  (_iconOnly
                      ? EdgeInsets.zero
                      : EdgeInsets.symmetric(horizontal: m.padH)),
              child: Center(widthFactor: _iconOnly ? null : 1, child: content),
            ),
          ),
        ],
      ),
    );

    Widget innerChild = clipped;
    if (widget.boxShadow != null) {
      innerChild = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius ?? BorderRadius.circular(100),
          boxShadow: widget.boxShadow,
        ),
        child: clipped,
      );
    }

    Widget button = AnimatedBuilder(
      animation: _press,
      child: innerChild,
      builder: (_, child) {
        final p = _press.value;
        final lift = (1 - p.clamp(0.0, 1.0));
        return Transform.scale(
          scale: 1 - (0.04 * p),
          child: CustomPaint(
            painter: widget.boxShadow != null
                ? null
                : _GlassShadowPainter(
                    color: tint.withValues(
                      alpha: (filled ? 0.225 : 0.15) * lift * dim,
                    ),
                    blur: 10 + 14 * lift,
                    dy: 3 + 7 * lift,
                    borderRadius: widget.borderRadius,
                  ),
            foregroundPainter: _GlassBorderPainter(
              colors: borderColors,
              width: 1.4,
              borderRadius: widget.borderRadius,
            ),
            child: child,
          ),
        );
      },
    );

    button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _down,
      onTapUp: (_) => _release(),
      onTapCancel: _release,
      onTap: _enabled
          ? () {
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onPressed!();
            }
          : null,
      child: button,
    );

    button = AnimatedBuilder(
      animation: _intro,
      child: button,
      builder: (_, child) {
        final v = Curves.easeOutBack.transform(_intro.value);
        return Transform.scale(scale: 0.85 + 0.15 * v, child: child);
      },
    );

    if (widget.expanded && !_iconOnly) {
      button = SizedBox(width: double.infinity, child: button);
    }

    button = Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label ?? widget.tooltip,
      child: button,
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

enum GlassFabSize { mini, regular, large }

enum GlassFabVariant { filled, tinted, glass }

class GlassFab extends StatefulWidget {
  final IconData icon;
  final String? label;
  final bool extended;
  final VoidCallback? onPressed;
  final Color? color;
  final GlassFabSize size;
  final GlassFabVariant variant;
  final bool loading;
  final int? badgeCount;
  final double iconTurns;
  final bool pulse;
  final bool blur;
  final bool shine;
  final bool haptic;
  final bool animateIn;
  final String? tooltip;

  const GlassFab({
    super.key,
    required this.icon,
    this.label,
    this.extended = true,
    this.onPressed,
    this.color,
    this.size = GlassFabSize.regular,
    this.variant = GlassFabVariant.filled,
    this.loading = false,
    this.badgeCount,
    this.iconTurns = 0,
    this.pulse = false,
    this.blur = true,
    this.shine = true,
    this.haptic = true,
    this.animateIn = true,
    this.tooltip,
  });

  @override
  State<GlassFab> createState() => _GlassFabState();
}

class _GlassFabState extends State<GlassFab> with TickerProviderStateMixin {
  late final AnimationController _press;
  late final AnimationController _glow;
  late final AnimationController _shine;
  late final AnimationController _intro;
  late final AnimationController _pulse;

  Alignment _touch = Alignment.center;

  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 320,
    damping: 14,
  );

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  void initState() {
    super.initState();
    _press = AnimationController.unbounded(vsync: this, value: 0);
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 450),
    );
    _shine = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
      value: widget.animateIn ? 0 : 1,
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.animateIn) _intro.forward();
    if (widget.pulse) _pulse.repeat(reverse: true);
    if (widget.shine) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) _shine.forward(from: 0);
      });
    }
    if (widget.loading) _loopShine();
  }

  @override
  void didUpdateWidget(covariant GlassFab old) {
    super.didUpdateWidget(old);
    if (widget.loading && !old.loading) {
      _loopShine();
    } else if (!widget.loading && old.loading) {
      _shine.stop();
    }
    if (widget.pulse && !old.pulse) {
      _pulse.repeat(reverse: true);
    } else if (!widget.pulse && old.pulse) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  void _loopShine() {
    if (!mounted || !widget.loading || !widget.shine) return;
    _shine.forward(from: 0).whenComplete(() {
      if (mounted && widget.loading) {
        Future.delayed(const Duration(milliseconds: 400), _loopShine);
      }
    });
  }

  @override
  void dispose() {
    _press.dispose();
    _glow.dispose();
    _shine.dispose();
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _down(TapDownDetails d) {
    if (!_enabled) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final s = box.size;
      _touch = Alignment(
        (d.localPosition.dx / s.width * 2 - 1).clamp(-1.0, 1.0),
        (d.localPosition.dy / s.height * 2 - 1).clamp(-1.0, 1.0),
      );
    }
    _press.animateTo(
      1,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
    );
    _glow.forward();
    if (widget.shine && !widget.loading) _shine.forward(from: 0);
  }

  void _release() {
    _glow.reverse();
    if (_press.value == 0) return;
    _press.animateWith(SpringSimulation(_spring, _press.value, 0, 0));
  }

  ({double h, double icon, double font, double padR, double gap}) get _m {
    switch (widget.size) {
      case GlassFabSize.mini:
        return (h: 44, icon: 20, font: 12.5, padR: 16, gap: 6);
      case GlassFabSize.regular:
        return (h: 58, icon: 26, font: 14.5, padR: 22, gap: 8);
      case GlassFabSize.large:
        return (h: 74, icon: 32, font: 16.5, padR: 28, gap: 10);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = widget.color ?? cs.primary;
    final m = _m;
    final filled = widget.variant == GlassFabVariant.filled;
    final glassy = widget.variant == GlassFabVariant.glass;
    final dim = widget.onPressed == null ? 0.5 : 1.0;
    final showLabel = widget.label != null && widget.extended;

    final baseContent = filled
        ? Colors.white
        : (isDark
              ? Color.lerp(tint, Colors.white, 0.30)!
              : Color.lerp(tint, Colors.black, 0.25)!);
    final contentColor = baseContent.withValues(alpha: dim);

    final List<Color> fill =
        (filled
                ? [
                    Color.lerp(
                      tint,
                      Colors.white,
                      0.20,
                    )!.withValues(alpha: 0.95),
                    tint.withValues(alpha: 0.82),
                  ]
                : glassy
                ? [
                    Colors.white.withValues(alpha: isDark ? 0.16 : 0.50),
                    tint.withValues(alpha: isDark ? 0.10 : 0.06),
                  ]
                : [
                    tint.withValues(alpha: isDark ? 0.34 : 0.22),
                    tint.withValues(alpha: isDark ? 0.16 : 0.10),
                  ])
            .map((c) => c.withValues(alpha: c.a * dim))
            .toList();

    final borderColors = <Color>[
      Colors.white.withValues(alpha: (isDark ? 0.60 : 0.95) * dim),
      tint.withValues(alpha: (filled ? 0.25 : 0.15) * dim),
      tint.withValues(alpha: (filled ? 0.70 : 0.50) * dim),
    ];

    final Widget iconW = widget.loading
        ? AppCircularProgressIndicator(
            size: m.icon,
            strokeWidth: 2.6,
            color: contentColor,
          )
        : AnimatedRotation(
            turns: widget.iconTurns,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutBack,
            child: Icon(widget.icon, size: m.icon, color: contentColor),
          );

    final sidePad = (m.h - m.icon) / 2;

    final content = AnimatedSize(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: Alignment.centerLeft,
      child: CommonContainer(
        height: m.h,
        padding: EdgeInsetsDirectional.only(
          start: sidePad,
          end: showLabel ? m.padR : sidePad,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            iconW,
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
              child: showLabel
                  ? Padding(
                      key: const ValueKey('label'),
                      padding: EdgeInsets.only(left: m.gap),
                      child: Text(
                        widget.label!,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: contentColor,
                          fontSize: m.font,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                          height: 1.1,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('empty')),
            ),
          ],
        ),
      ),
    );

    final Widget clipped = ClipPath(
      clipper: const ShapeBorderClipper(shape: StadiumBorder()),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (widget.blur)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: const SizedBox.expand(),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: fill,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: m.h * 0.5,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(
                        alpha: (filled ? 0.32 : (isDark ? 0.16 : 0.45)) * dim,
                      ),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _glow,
                builder: (_, _) {
                  final g = _glow.value.clamp(0.0, 1.0);
                  if (g == 0) return const SizedBox.shrink();
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: _touch,
                        radius: 0.95,
                        colors: [
                          Colors.white.withValues(alpha: 0.50 * g),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (widget.shine)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _shine,
                  builder: (_, _) {
                    if (!_shine.isAnimating) return const SizedBox.shrink();
                    final t = Curves.easeInOut.transform(_shine.value);
                    return LayoutBuilder(
                      builder: (_, c) {
                        final w = c.maxWidth;
                        final bandW = w * 0.45;
                        final left = -bandW + t * (w + bandW * 2);
                        return Stack(
                          children: [
                            Positioned(
                              left: left,
                              top: 0,
                              bottom: 0,
                              width: bandW,
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.skewX(-0.4),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0),
                                        Colors.white.withValues(
                                          alpha: filled ? 0.50 : 0.65,
                                        ),
                                        Colors.white.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          content,
        ],
      ),
    );

    Widget button = AnimatedBuilder(
      animation: Listenable.merge([_press, _pulse]),
      child: clipped,
      builder: (_, child) {
        final p = _press.value;
        final lift = (1 - p.clamp(0.0, 1.0));
        final pu = Curves.easeInOut.transform(_pulse.value);
        return Transform.scale(
          scale: 1 - (0.04 * p) + (0.03 * pu),
          child: CustomPaint(
            painter: _GlassShadowPainter(
              color: tint.withValues(
                alpha:
                    ((filled ? 0.25 : 0.16) + 0.125 * pu).clamp(0.0, 1.0) *
                    lift *
                    dim,
              ),
              blur: (14 + 16 * lift) + 14 * pu,
              dy: 4 + 8 * lift,
            ),
            foregroundPainter: _GlassBorderPainter(
              colors: borderColors,
              width: 1.5,
            ),
            child: child,
          ),
        );
      },
    );

    button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _down,
      onTapUp: (_) => _release(),
      onTapCancel: _release,
      onTap: _enabled
          ? () {
              if (widget.haptic) HapticFeedback.mediumImpact();
              widget.onPressed!();
            }
          : null,
      child: button,
    );

    final count = widget.badgeCount ?? 0;
    button = Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          top: -3,
          right: -3,
          child: IgnorePointer(
            child: AnimatedScale(
              scale: count > 0 ? 1 : 0,
              duration: const Duration(milliseconds: 350),
              curve: Curves.elasticOut,
              child: CommonContainer(
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.6),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE53935).withValues(alpha: 0.45),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    button = AnimatedBuilder(
      animation: _intro,
      child: button,
      builder: (_, child) {
        final v = Curves.elasticOut.transform(_intro.value);
        return Transform.scale(scale: 0.3 + 0.7 * v, child: child);
      },
    );

    button = Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label ?? widget.tooltip,
      child: button,
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

class GlassFabAction {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  const GlassFabAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });
}

class GlassFabMenu extends StatefulWidget {
  final List<GlassFabAction> actions;
  final IconData icon;
  final Color? color;
  final GlassFabSize size;
  final String? tooltip;

  const GlassFabMenu({
    super.key,
    required this.actions,
    this.icon = Icons.add_rounded,
    this.color,
    this.size = GlassFabSize.regular,
    this.tooltip,
  });

  @override
  State<GlassFabMenu> createState() => _GlassFabMenuState();
}

class _GlassFabMenuState extends State<GlassFabMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      reverseDuration: const Duration(milliseconds: 260),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    _open ? _c.forward() : _c.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final n = widget.actions.length;

    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final items = <Widget>[];
        if (!_c.isDismissed) {
          for (int i = n - 1; i >= 0; i--) {
            final a = widget.actions[i];
            final start = (i * 0.12).clamp(0.0, 0.6);
            final anim = CurvedAnimation(
              parent: _c,
              curve: Interval(
                start,
                (start + 0.5).clamp(0.0, 1.0),
                curve: Curves.easeOutBack,
              ),
              reverseCurve: Curves.easeIn,
            );
            items.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.4),
                    end: Offset.zero,
                  ).animate(anim),
                  child: ScaleTransition(
                    scale: anim,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CommonContainer(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surface.withValues(
                              alpha: isDark ? 0.80 : 0.92,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(
                                alpha: isDark ? 0.18 : 0.8,
                              ),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.35 : 0.10,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            a.label,
                            style: TextStyle(
                              color: cs.onSurface,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        12.horizontalSpace,
                        GlassFab(
                          icon: a.icon,
                          size: GlassFabSize.mini,
                          color: a.color ?? widget.color,
                          variant: GlassFabVariant.tinted,
                          blur: false,
                          shine: false,
                          animateIn: false,
                          tooltip: a.label,
                          onPressed: () {
                            _toggle();
                            a.onPressed();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ...items,
            GlassFab(
              icon: widget.icon,
              size: widget.size,
              color: widget.color,
              iconTurns: _open ? 0.125 : 0,
              tooltip: widget.tooltip ?? (_open ? 'Close' : 'Menu'),
              onPressed: _toggle,
            ),
          ],
        );
      },
    );
  }
}

class _GlassShadowPainter extends CustomPainter {
  final Color color;
  final double blur;
  final double dy;
  final BorderRadiusGeometry? borderRadius;

  const _GlassShadowPainter({
    required this.color,
    required this.blur,
    required this.dy,
    this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a == 0) return;

    final RRect rrect;
    if (borderRadius != null) {
      rrect = borderRadius!
          .resolve(TextDirection.ltr)
          .toRRect(Offset.zero & size);
    } else {
      rrect = RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(size.height / 2),
      );
    }

    final outer = Path()
      ..addRect(Rect.fromLTRB(-160, -160, size.width + 160, size.height + 160));
    final outside = Path.combine(
      PathOperation.difference,
      outer,
      Path()..addRRect(rrect),
    );

    canvas.save();
    canvas.clipPath(outside);
    canvas.drawRRect(
      rrect.shift(Offset(0, dy)).deflate(3),
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlassShadowPainter o) =>
      o.color != color ||
      o.blur != blur ||
      o.dy != dy ||
      o.borderRadius != borderRadius;
}

class _GlassBorderPainter extends CustomPainter {
  final List<Color> colors;
  final double width;
  final BorderRadiusGeometry? borderRadius;

  const _GlassBorderPainter({
    required this.colors,
    required this.width,
    this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final RRect rRect;
    if (borderRadius != null) {
      rRect = borderRadius!
          .resolve(TextDirection.ltr)
          .toRRect(rect)
          .deflate(width / 2);
    } else {
      rRect = RRect.fromRectAndRadius(
        rect.deflate(width / 2),
        Radius.circular(size.height / 2 - width / 2),
      );
    }
    canvas.drawRRect(
      rRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassBorderPainter o) =>
      o.colors != colors || o.width != width || o.borderRadius != borderRadius;
}
