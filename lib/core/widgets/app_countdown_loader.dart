import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class AppCircularCountdownLoader extends StatefulWidget {
  final int totalSeconds;
  final int remainingSeconds;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final TextStyle? textStyle;
  final bool showText;

  const AppCircularCountdownLoader({
    super.key,
    required this.totalSeconds,
    required this.remainingSeconds,
    this.size = 32.0,
    this.strokeWidth = 2.5,
    this.color,
    this.trackColor,
    this.textStyle,
    this.showText = true,
  });

  @override
  State<AppCircularCountdownLoader> createState() =>
      _AppCircularCountdownLoaderState();
}

class _AppCircularCountdownLoaderState extends State<AppCircularCountdownLoader>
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
    final theme = Theme.of(context);
    final activeColor = widget.color ?? theme.colorScheme.primary;
    final bgTrack = widget.trackColor ?? activeColor.withValues(alpha: 0.18);

    final safeTotal = widget.totalSeconds > 0 ? widget.totalSeconds : 1;
    final safeRemaining = widget.remainingSeconds.clamp(0, safeTotal);
    final progress = safeRemaining / safeTotal;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _CountdownPainter(
                  progress: progress,
                  strokeWidth: widget.strokeWidth,
                  color: activeColor,
                  trackColor: bgTrack,
                  rotationAngle: _controller.value * 2 * math.pi,
                ),
              );
            },
          ),
          if (widget.showText && widget.size >= 18)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Text(
                '$safeRemaining',
                key: ValueKey<int>(safeRemaining),
                style:
                    widget.textStyle ??
                    TextStyle(
                      fontSize: widget.size * 0.42,
                      fontWeight: FontWeight.w900,
                      color: activeColor,
                      height: 1.0,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CountdownPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final double rotationAngle;

  _CountdownPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
    required this.rotationAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    final startAngle = -math.pi / 2 + rotationAngle;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CountdownPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.rotationAngle != rotationAngle ||
        oldDelegate.color != color;
  }
}
