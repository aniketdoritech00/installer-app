import 'dart:math' as math;
import 'dart:ui';

import 'package:di_cqur/core/utils/app_exports.dart';

class CustomBottomNavigationBar extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;

  const CustomBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
  });

  static const items = <_NavItem>[
    _NavItem(
      icon: Icons.device_hub_outlined,
      activeIcon: Icons.device_hub_rounded,
      label: 'Device',
    ),
    _NavItem(
      icon: Icons.alarm_add_outlined,
      activeIcon: Icons.alarm_rounded,
      label: 'Alarms',
    ),
    // Add more items here
  ];

  @override
  State<CustomBottomNavigationBar> createState() =>
      _CustomBottomNavigationBarState();
}

class _CustomBottomNavigationBarState extends State<CustomBottomNavigationBar>
    with SingleTickerProviderStateMixin {
  static const double _itemW = 88;
  static const double _h = 50;
  static const double _pad = 6;
  static const double _radius = 36;
  static const double _pillBlur = 8; // 0 = pill blur band

  late final AnimationController _ctrl;
  late double _startL, _startR, _endL, _endR;
  bool _movingRight = true;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
      value: 1,
    );
    _startL = _endL = widget.selectedIndex * _itemW;
    _startR = _endR = _startL + _itemW;
  }

  @override
  void didUpdateWidget(covariant CustomBottomNavigationBar old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex) {
      final e = _edges(_ctrl.value);
      _startL = e.$1;
      _startR = e.$2;
      _endL = widget.selectedIndex * _itemW;
      _endR = _endL + _itemW;
      _movingRight = widget.selectedIndex > old.selectedIndex;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  (double, double) _edges(double t) {
    final lead = Curves.easeOutCubic.transform(t);
    final trail = const Interval(
      0.18,
      1.0,
      curve: Curves.easeInOutCubic,
    ).transform(t);
    final lT = _movingRight ? trail : lead;
    final rT = _movingRight ? lead : trail;
    return (lerpDouble(_startL, _endL, lT)!, lerpDouble(_startR, _endR, rT)!);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = CustomBottomNavigationBar.items;
    final n = items.length;

    return SafeArea(
      top: false,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 50 * (1 - v)),
            child: Transform.scale(scale: 0.92 + 0.08 * v, child: child),
          ),
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_radius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                  child: Container(
                    padding: const EdgeInsets.all(_pad),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(_radius),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                Colors.white.withValues(alpha: 0.12),
                                Colors.white.withValues(alpha: 0.04),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.38),
                                Colors.white.withValues(alpha: 0.14),
                              ],
                      ),
                    ),
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(_radius),
                      border: GradientBoxBorder(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(
                              alpha: isDark ? 0.45 : 0.95,
                            ),
                            Colors.white.withValues(alpha: 0.08),
                            Colors.white.withValues(
                              alpha: isDark ? 0.20 : 0.60,
                            ),
                          ],
                        ),
                        width: 1.2,
                      ),
                    ),
                    child: SizedBox(
                      width: n * _itemW,
                      height: _h,
                      child: Stack(
                        children: [
                          // Liquid transparent indicator
                          AnimatedBuilder(
                            animation: _ctrl,
                            builder: (context, _) {
                              final t = _ctrl.value;
                              final (l, r) = _edges(t);
                              final squash = math.sin(math.pi * t) * 5;
                              Widget pill = _LiquidPill(
                                color: cs.primary,
                                isDark: isDark,
                              );
                              if (_pillBlur > 0) {
                                pill = ClipRRect(
                                  borderRadius: BorderRadius.circular(30),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: _pillBlur,
                                      sigmaY: _pillBlur,
                                    ),
                                    child: pill,
                                  ),
                                );
                              }
                              return Positioned(
                                left: l,
                                width: r - l,
                                top: squash,
                                bottom: squash,
                                child: pill,
                              );
                            },
                          ),
                          Row(
                            children: List.generate(n, (i) {
                              return _NavItemButton(
                                item: items[i],
                                selected: widget.selectedIndex == i,
                                colors: cs,
                                width: _itemW,
                                height: _h,
                                onTap: () {
                                  if (widget.selectedIndex != i) {
                                    HapticFeedback.selectionClick();
                                  }
                                  widget.onItemTapped(i);
                                },
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidPill extends StatelessWidget {
  final Color color;
  final bool isDark;

  static const double _fill = 0.55;

  const _LiquidPill({required this.color, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: (isDark ? 0.10 : 0.22) * _fill),
            color.withValues(alpha: (isDark ? 0.16 : 0.10) * _fill),
          ],
        ),
        border: Border.all(
          width: 1,
          color: Colors.white.withValues(alpha: isDark ? 0.22 : 0.55),
        ),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: FractionallySizedBox(
          widthFactor: 0.6,
          child: Container(
            height: 1.5,
            margin: const EdgeInsets.only(top: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: isDark ? 0.45 : 0.85),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItemButton extends StatefulWidget {
  final _NavItem item;
  final bool selected;
  final ColorScheme colors;
  final double width;
  final double height;
  final VoidCallback onTap;

  const _NavItemButton({
    required this.item,
    required this.selected,
    required this.colors,
    required this.width,
    required this.height,
    required this.onTap,
  });

  @override
  State<_NavItemButton> createState() => _NavItemButtonState();
}

class _NavItemButtonState extends State<_NavItemButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final cs = widget.colors;
    final selected = widget.selected;
    final color = selected ? cs.primary : cs.onSurface.withValues(alpha: 0.62);

    return Semantics(
      button: true,
      selected: selected,
      label: widget.item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOut,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSlide(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutBack,
                  offset: selected ? const Offset(0, -0.06) : Offset.zero,
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    scale: selected ? 1.18 : 1.0,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: cs.primary.withValues(alpha: 0.30),
                                  blurRadius: 16,
                                  spreadRadius: 1,
                                ),
                              ]
                            : const [],
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, anim) =>
                            FadeTransition(opacity: anim, child: child),
                        child: Icon(
                          selected ? widget.item.activeIcon : widget.item.icon,
                          key: ValueKey(selected),
                          size: 24,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ),
                3.verticalSpace,
                AnimatedSlide(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  offset: selected ? Offset.zero : const Offset(0, 0.12),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: selected ? 1 : 0.75,
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOut,
                      style: TextStyle(
                        color: color,
                        fontSize: 11.5,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                      child: Text(
                        widget.item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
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

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class GradientBoxBorder extends BoxBorder {
  final Gradient gradient;
  final double width;

  const GradientBoxBorder({required this.gradient, this.width = 1});

  @override
  BorderSide get bottom => BorderSide.none;

  @override
  BorderSide get top => BorderSide.none;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(width);

  @override
  bool get isUniform => true;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final inner = rect.deflate(width / 2);
    if (borderRadius != null) {
      canvas.drawRRect(borderRadius.toRRect(inner), paint);
    } else {
      canvas.drawRect(inner, paint);
    }
  }

  @override
  ShapeBorder scale(double t) =>
      GradientBoxBorder(gradient: gradient, width: width * t);
}
