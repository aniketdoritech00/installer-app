import 'package:di_cqur/core/utils/app_exports.dart';
import 'dart:math' as math;

class SyncIllustration extends StatefulWidget {
  final Color color;
  final bool isSyncing;

  const SyncIllustration({super.key, required this.color, this.isSyncing = false});

  @override
  State<SyncIllustration> createState() => _SyncIllustrationState();
}

class _SyncIllustrationState extends State<SyncIllustration> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    if (widget.isSyncing) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(SyncIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSyncing != oldWidget.isSyncing) {
      if (widget.isSyncing) {
        _controller.repeat();
      } else {
        _controller.stop();
        // Optional: smoothly animate to nearest 0 rotation
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: SizedBox(
        height: 185,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CommonContainer(
              width: 175,
              height: 175,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.05),
              ),
            ),
            CommonContainer(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.08),
              ),
            ),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _controller.value * 2 * math.pi,
                  child: CommonContainer(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.surface,
                      border: Border.all(color: widget.color.withValues(alpha: 0.12)),
                      boxShadow: [
                        BoxShadow(
                          color: widget.color.withValues(alpha: 0.14),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(Icons.schedule_rounded, size: 58, color: widget.color),
                  ),
                );
              },
            ),
            Positioned(
              top: 12,
              right: 88,
              child: _FloatingIcon(icon: Icons.sync_rounded, color: widget.color),
            ),
            Positioned(
              bottom: 12,
              left: 86,
              child: _FloatingIcon(icon: Icons.access_time_rounded, color: widget.color),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _FloatingIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CommonContainer(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.20), blurRadius: 12),
        ],
      ),
      child: Icon(icon, size: 19, color: colors.onPrimary),
    );
  }
}
