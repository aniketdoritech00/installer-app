import 'dart:math' as math;
import 'package:di_cqur/core/utils/app_exports.dart';

class AppCircularProgressIndicator extends StatefulWidget {
  final double size;
  final double strokeWidth;
  final StrokeCap strokeCap;
  final Color? color;
  final Color? trackColor;
  final double? value;
  final bool enableGlow;

  const AppCircularProgressIndicator({
    super.key,
    this.size = 20.0,
    this.strokeWidth = 2.8,
    this.strokeCap = StrokeCap.round,
    this.color,
    this.trackColor,
    this.value,
    this.enableGlow = false,
  });

  factory AppCircularProgressIndicator.small({
    Key? key,
    Color? color,
    double? value,
    bool enableGlow = false,
  }) {
    return AppCircularProgressIndicator(
      key: key,
      size: 16.0,
      strokeWidth: 2.2,
      color: color,
      value: value,
      enableGlow: enableGlow,
    );
  }

  factory AppCircularProgressIndicator.large({
    Key? key,
    Color? color,
    double? value,
    bool enableGlow = true,
  }) {
    return AppCircularProgressIndicator(
      key: key,
      size: 42.0,
      strokeWidth: 4.0,
      color: color,
      value: value,
      enableGlow: enableGlow,
    );
  }

  @override
  State<AppCircularProgressIndicator> createState() =>
      _AppCircularProgressIndicatorState();
}

class _AppCircularProgressIndicatorState
    extends State<AppCircularProgressIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.value == null) {
      _rotationController.repeat();
    }
  }

  @override
  void didUpdateWidget(AppCircularProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == null && oldWidget.value != null) {
      _rotationController.repeat();
    } else if (widget.value != null && _rotationController.isAnimating) {
      _rotationController.stop();
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = widget.color ?? Theme.of(context).colorScheme.primary;
    final baseTrackColor =
        widget.trackColor ??
        (widget.color != null
            ? widget.color!.commonOpacity(0.12)
            : Theme.of(context).colorScheme.primary.commonOpacity(0.12));

    if (widget.value == null) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _rotationController,
          builder: (context, _) {
            return Transform.rotate(
              angle: _rotationController.value * 2 * math.pi,
              child: CustomPaint(
                painter: _IndeterminateCircularPainter(
                  color: themeColor,
                  trackColor: baseTrackColor,
                  strokeWidth: widget.strokeWidth,
                  strokeCap: widget.strokeCap,
                  enableGlow: widget.enableGlow,
                ),
              ),
            );
          },
        ),
      );
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 500),
        curve: Curves.fastOutSlowIn,
        tween: Tween<double>(end: widget.value!.clamp(0.0, 1.0)),
        builder: (context, animatedValue, _) {
          return CustomPaint(
            painter: _DeterminateCircularPainter(
              progress: animatedValue,
              color: themeColor,
              trackColor: baseTrackColor,
              strokeWidth: widget.strokeWidth,
              strokeCap: widget.strokeCap,
              enableGlow: widget.enableGlow,
            ),
          );
        },
      ),
    );
  }
}

class _IndeterminateCircularPainter extends CustomPainter {
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final StrokeCap strokeCap;
  final bool enableGlow;

  _IndeterminateCircularPainter({
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.strokeCap,
    required this.enableGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Fixed Track Paint Syntax
    final trackPaint = Paint()
      ..strokeWidth = strokeWidth
      ..color = trackColor
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (enableGlow) {
      final glowPaint = Paint()
        ..strokeWidth = strokeWidth * 1.8
        ..color = color.commonOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeCap = strokeCap
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 1.35,
        false,
        glowPaint,
      );
    }

    final activePaint = Paint()
      ..strokeWidth = strokeWidth
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = strokeCap;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.35,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _IndeterminateCircularPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.enableGlow != enableGlow;
}

class _DeterminateCircularPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final StrokeCap strokeCap;
  final bool enableGlow;

  _DeterminateCircularPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.strokeCap,
    required this.enableGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final sweepAngle = 2 * math.pi * progress;

    final trackPaint = Paint()
      ..strokeWidth = strokeWidth
      ..color = trackColor
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    if (enableGlow) {
      final glowPaint = Paint()
        ..strokeWidth = strokeWidth * 1.5
        ..color = color.commonOpacity(0.4)
        ..style = PaintingStyle.stroke
        ..strokeCap = strokeCap
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        glowPaint,
      );
    }

    final activePaint = Paint()
      ..strokeWidth = strokeWidth
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = strokeCap;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DeterminateCircularPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.enableGlow != enableGlow;
  }
}

// ==========================================
// 2. ONE-SIDE FLOW LINEAR PROGRESS INDICATOR
// ==========================================

/// A sleek linear progress bar with continuous Left-to-Right one-direction flow.
class AppLinearProgressIndicator extends StatelessWidget {
  final double? value;
  final double height;
  final Color? color;
  final List<Color>? gradientColors;
  final Color? backgroundColor;
  final BorderRadiusGeometry? borderRadius;
  final bool enableShimmer;

  const AppLinearProgressIndicator({
    super.key,
    this.value,
    this.height = 6.0,
    this.color,
    this.gradientColors,
    this.backgroundColor,
    this.borderRadius,
    this.enableShimmer = true,
  });

  factory AppLinearProgressIndicator.thin({
    Key? key,
    double? value,
    Color? color,
    List<Color>? gradientColors,
  }) {
    return AppLinearProgressIndicator(
      key: key,
      value: value,
      height: 3.5,
      color: color,
      gradientColors: gradientColors,
      enableShimmer: false,
    );
  }

  factory AppLinearProgressIndicator.thick({
    Key? key,
    double? value,
    Color? color,
    List<Color>? gradientColors,
  }) {
    return AppLinearProgressIndicator(
      key: key,
      value: value,
      height: 10.0,
      color: color,
      gradientColors: gradientColors,
      enableShimmer: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? Theme.of(context).colorScheme.primary;
    final trackColor =
        backgroundColor ??
        (color != null
            ? color!.commonOpacity(0.12)
            : Theme.of(context).colorScheme.primary.commonOpacity(0.12));
    final effectiveRadius = borderRadius ?? BorderRadius.circular(height);

    final List<Color> activeGradients =
        gradientColors ?? [activeColor, activeColor.commonOpacity(0.85)];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: height,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: effectiveRadius,
      ),
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: value == null
            ? _OneSideFlowLinearBar(
                gradientColors: activeGradients,
                height: height,
              )
            : _DeterminateLinearBar(
                value: value!.clamp(0.0, 1.0),
                gradientColors: activeGradients,
                height: height,
                enableShimmer: enableShimmer,
              ),
      ),
    );
  }
}

/// Indeterminate State: Continuous Left-To-Right Wave Flow Animation
class _OneSideFlowLinearBar extends StatefulWidget {
  final List<Color> gradientColors;
  final double height;

  const _OneSideFlowLinearBar({
    required this.gradientColors,
    required this.height,
  });

  @override
  State<_OneSideFlowLinearBar> createState() => _OneSideFlowLinearBarState();
}

class _OneSideFlowLinearBarState extends State<_OneSideFlowLinearBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // Continuous left-to-right sweep from -1.0 to +1.0 alignment offset
        final startX = -1.0 + (_controller.value * 2.0);
        return FractionallySizedBox(
          widthFactor: 0.35,
          alignment: Alignment(startX, 0.0),
          child: CommonContainer(
            height: widget.height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  widget.gradientColors.first.commonOpacity(0.1),
                  ...widget.gradientColors,
                  widget.gradientColors.last.commonOpacity(0.1),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Determinate State: Smooth Progress with One-Direction Light Stream Overlay
class _DeterminateLinearBar extends StatefulWidget {
  final double value;
  final List<Color> gradientColors;
  final double height;
  final bool enableShimmer;

  const _DeterminateLinearBar({
    required this.value,
    required this.gradientColors,
    required this.height,
    required this.enableShimmer,
  });

  @override
  State<_DeterminateLinearBar> createState() => _DeterminateLinearBarState();
}

class _DeterminateLinearBarState extends State<_DeterminateLinearBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (widget.enableShimmer) {
      _shimmerController.repeat();
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 650),
      curve: Curves.fastOutSlowIn,
      tween: Tween<double>(end: widget.value),
      builder: (context, animatedProgress, _) {
        return Stack(
          children: [
            FractionallySizedBox(
              widthFactor: animatedProgress,
              child: CommonContainer(
                height: widget.height,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: widget.gradientColors,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),
            if (widget.enableShimmer && animatedProgress > 0)
              FractionallySizedBox(
                widthFactor: animatedProgress,
                child: AnimatedBuilder(
                  animation: _shimmerController,
                  builder: (context, _) {
                    final shimmerOffset =
                        -1.0 + (_shimmerController.value * 3.0);
                    return CommonContainer(
                      height: widget.height,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(shimmerOffset, 0),
                          end: Alignment(shimmerOffset + 0.4, 0),
                          colors: [
                            Colors.white.commonOpacity(0.0),
                            Colors.white.commonOpacity(0.45),
                            Colors.white.commonOpacity(0.0),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
