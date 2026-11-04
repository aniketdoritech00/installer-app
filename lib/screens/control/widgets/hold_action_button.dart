import 'dart:math' as math;
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';

class HoldActionButton extends StatefulWidget {
  final String title;
  final String idleSubtitle;
  final String holdingSubtitle;
  final String sendingTitle;
  final String sendingSubtitle;
  final IconData icon;
  final Color color;
  final Duration holdDuration;
  final double movementTolerance;
  final Future<void> Function() onCompleted;
  final VoidCallback? onError;
  const HoldActionButton({
    super.key,
    required this.title,
    required this.idleSubtitle,
    required this.holdingSubtitle,
    required this.sendingTitle,
    required this.sendingSubtitle,
    required this.icon,
    required this.color,
    required this.onCompleted,
    this.onError,
    this.holdDuration = const Duration(seconds: 3),
    this.movementTolerance = 35.0,
  });

  static bool get isAnyHoldingOrSending =>
      _HoldActionButtonState.activeButtonNotifier.value != null;

  static ValueNotifier<Object?> get activeButtonNotifier =>
      _HoldActionButtonState.activeButtonNotifier;

  /// Manually acquire the global button lock (e.g. for external clicks like E-MCP)
  static void lock(Object key) {
    _HoldActionButtonState.activeButtonNotifier.value = key;
  }

  /// Manually release the global button lock
  static void unlock(Object key) {
    if (_HoldActionButtonState.activeButtonNotifier.value == key) {
      _HoldActionButtonState.activeButtonNotifier.value = null;
    }
  }

  @override
  State<HoldActionButton> createState() => _HoldActionButtonState();
}

class _HoldActionButtonState extends State<HoldActionButton>
    with TickerProviderStateMixin {
  static final ValueNotifier<Object?> activeButtonNotifier =
      ValueNotifier<Object?>(null);

  bool get _isAnotherButtonActive =>
      activeButtonNotifier.value != null && activeButtonNotifier.value != this;

  late final AnimationController _holdController;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;
  late final Animation<double> _pulseOpacity;

  late final AnimationController _sendingController;

  Timer? _holdTimer;
  bool _isHolding = false;
  bool _isSending = false;
  Offset? _startPosition;
  int? _activePointerId;
  int _lastHapticTick = 0;

  @override
  void initState() {
    super.initState();

    activeButtonNotifier.addListener(_onActiveButtonChanged);

    _holdController = AnimationController(
      vsync: this,
      duration: widget.holdDuration,
    )..addListener(_onHoldProgressChanged);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _pulseScale = Tween<double>(begin: 1.0, end: 1.28).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutQuad),
    );

    _pulseOpacity = Tween<double>(begin: 0.35, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutQuad),
    );

    _sendingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  void _onActiveButtonChanged() {
    if (mounted) setState(() {});
  }

  void _onHoldProgressChanged() {
    if (!_isHolding) return;
    final progress = _holdController.value;

    final tick = (progress * 3).floor();
    if (tick > _lastHapticTick && tick > 0 && tick < 3) {
      _lastHapticTick = tick;
      if (tick == 1) {
        HapticFeedback.lightImpact();
      } else if (tick == 2) {
        HapticFeedback.mediumImpact();
      }
    }
  }

  @override
  void dispose() {
    activeButtonNotifier.removeListener(_onActiveButtonChanged);
    if (activeButtonNotifier.value == this) {
      activeButtonNotifier.value = null;
    }
    _holdTimer?.cancel();
    _holdController.dispose();
    _pulseController.dispose();
    _sendingController.dispose();
    super.dispose();
  }

  void _startHold(PointerDownEvent event, bool isDisabled) {
    if (isDisabled || _isHolding || _isSending || _isAnotherButtonActive || _activePointerId != null) {
      return;
    }

    _activePointerId = event.pointer;
    activeButtonNotifier.value = this;
    _startPosition = event.position;
    _lastHapticTick = 0;
    _holdTimer?.cancel();

    HapticFeedback.mediumImpact();

    setState(() {
      _isHolding = true;
    });

    _holdController
      ..stop()
      ..forward();

    final remainingDuration = Duration(
      milliseconds:
          (widget.holdDuration.inMilliseconds * (1 - _holdController.value))
              .ceil(),
    );
    _holdTimer = Timer(remainingDuration, () {
      if (!mounted) return;
      if (_isHolding && !_isSending) {
        _completeAction();
      }
    });
  }

  void _handleMove(PointerMoveEvent event) {
    if (event.pointer != _activePointerId) return;
    if (!_isHolding || _startPosition == null || _isSending) return;

    final distance = (event.position - _startPosition!).distance;
    if (distance > widget.movementTolerance) {
      _cancelHold();
    }
  }

  void _handleRelease(PointerEvent event) {
    if (event.pointer != _activePointerId) return;
    _activePointerId = null;
    if (!_isHolding || _isSending) return;
    _cancelHold();
  }

  void _cancelHold() {
    _activePointerId = null;
    if (!_isHolding || _isSending) return;

    if (activeButtonNotifier.value == this) {
      activeButtonNotifier.value = null;
    }

    _holdTimer?.cancel();
    _holdTimer = null;
    _startPosition = null;

    _holdController
      ..stop()
      ..reverse();

    if (!mounted) return;

    setState(() {
      _isHolding = false;
    });

    HapticFeedback.selectionClick();
  }

  Future<void> _completeAction() async {
    if (!mounted || _isSending) return;

    _activePointerId = null;
    _holdTimer?.cancel();
    _holdTimer = null;
    _startPosition = null;

    _holdController
      ..stop()
      ..value = 1.0;

    setState(() {
      _isHolding = false;
      _isSending = true;
    });

    _sendingController.repeat();
    HapticFeedback.heavyImpact();

    try {
      await widget.onCompleted();
      if (!mounted) return;
      _resetState();
    } catch (e) {
      if (!mounted) return;
      _resetState();
      widget.onError?.call();
    }
  }

  void _resetState() {
    _activePointerId = null;
    if (activeButtonNotifier.value == this) {
      activeButtonNotifier.value = null;
    }

    _holdTimer?.cancel();
    _holdTimer = null;
    _startPosition = null;
    _lastHapticTick = 0;

    _sendingController.stop();
    _holdController
      ..stop()
      ..reset();

    if (!mounted) return;

    setState(() {
      _isHolding = false;
      _isSending = false;
    });
  }

  String _title(double progress) {
    if (_isSending) return widget.sendingTitle;

    if (_isHolding) {
      final remainingMs =
          widget.holdDuration.inMilliseconds -
          (progress * widget.holdDuration.inMilliseconds);
      final remainingSec = (remainingMs / 1000).clamp(0.1, 3.0).ceil();
      return 'Hold ${remainingSec}s';
    }

    return widget.title;
  }

  String _subtitle(double progress) {
    if (_isSending) return widget.sendingSubtitle;
    if (_isHolding) return widget.holdingSubtitle;
    if (progress > 0) {
      return 'Hold again to continue • ${(progress * 100).round()}%';
    }
    return widget.idleSubtitle;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<CommandCubit, CommandState>(
      builder: (context, state) {
        final activeCommand = state.activeCommand;
        final bool isCommandActive =
            activeCommand != null &&
            (activeCommand.status == CommandStatus.waiting ||
                activeCommand.status == CommandStatus.queued);
        final bool isAnotherButtonActive = _isAnotherButtonActive;
        final bool isDisabled = isCommandActive || isAnotherButtonActive;

        return AnimatedBuilder(
          animation: Listenable.merge([
            _holdController,
            _pulseController,
            _sendingController,
            activeButtonNotifier,
          ]),
          builder: (context, child) {
            final progress = _holdController.value;
            final effectiveColor = _isSending ? Colors.orange : widget.color;

            final hasHoldProgress = progress > 0;
            final borderColor = _isSending
                ? Colors.orange.commonOpacity(0.5)
                : (hasHoldProgress
                      ? Color.lerp(
                          widget.color.commonOpacity(0.4),
                          widget.color,
                          progress,
                        )!
                      : widget.color.commonOpacity(0.28));

            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: isDisabled
                  ? null
                  : (event) => _startHold(event, isDisabled),
              onPointerMove: isDisabled
                  ? null
                  : (event) => _handleMove(event),
              onPointerUp: (event) => _handleRelease(event),
              onPointerCancel: (event) => _handleRelease(event),
              child: AnimatedScale(
                scale: _isHolding ? 0.95 : 1.0,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                child: Opacity(
                  opacity: isCommandActive
                      ? 0.45
                      : (isAnotherButtonActive ? 0.38 : 1.0),
                  child: CommonContainer(
                    height: 148,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark ? colors.surface : colors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: borderColor,
                        width: _isHolding ? 1.6 : 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _isSending
                              ? Colors.orange.commonOpacity(0.12)
                              : effectiveColor.commonOpacity(
                                  _isHolding ? 0.22 : 0.06,
                                ),
                          blurRadius: _isHolding ? 24 : 14,
                          spreadRadius: _isHolding ? 1.0 : 0,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        children: [
                          if (hasHoldProgress)
                            Positioned.fill(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: progress,
                                  widthFactor: 1.0,
                                  child: CommonContainer(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          effectiveColor.commonOpacity(0.18),
                                          effectiveColor.commonOpacity(0.04),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          if (hasHoldProgress)
                            Positioned.fill(
                              child: Opacity(
                                opacity: (progress * 0.9).clamp(0.0, 0.9),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      center: Alignment.center,
                                      radius: 0.9,
                                      colors: [
                                        effectiveColor.commonOpacity(0.20),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 12,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildAnimatedIcon(
                                    progress: progress,
                                    color: effectiveColor,
                                  ),
                                  10.verticalSpace,
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    transitionBuilder: (child, animation) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: SlideTransition(
                                          position: Tween<Offset>(
                                            begin: const Offset(0.0, 0.2),
                                            end: Offset.zero,
                                          ).animate(animation),
                                          child: child,
                                        ),
                                      );
                                    },
                                    child: Text(
                                      _title(progress),
                                      key: ValueKey<String>(_title(progress)),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.2,
                                        color: _isSending
                                            ? Colors.orange
                                            : (_isHolding
                                                  ? effectiveColor
                                                  : colors.onSurface),
                                      ),
                                    ),
                                  ),

                                  3.verticalSpace,

                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    transitionBuilder: (child, animation) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      );
                                    },
                                    child: Text(
                                      _subtitle(progress),
                                      key: ValueKey<String>(
                                        _subtitle(progress),
                                      ),
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.1,
                                        color: _isHolding
                                            ? effectiveColor.commonOpacity(0.85)
                                            : colors.onSurfaceVariant
                                                  .commonOpacity(0.72),
                                      ),
                                    ),
                                  ),
                                ],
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
          },
        );
      },
    );
  }

  Widget _buildAnimatedIcon({required double progress, required Color color}) {
    final double iconScale = _isHolding ? (1.0 + progress * 0.14) : 1.0;

    return SizedBox(
      width: 60,
      height: 60,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!_isHolding && !_isSending)
            ScaleTransition(
              scale: _pulseScale,
              child: CommonContainer(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.commonOpacity(_pulseOpacity.value),
                    width: 1.5,
                  ),
                ),
              ),
            ),

          CustomPaint(
            size: const Size(58, 58),
            painter: _RingProgressPainter(
              progress: progress,
              color: color,
              trackColor: color.commonOpacity(0.12),
              isHolding: _isHolding,
            ),
          ),
          Transform.scale(
            scale: iconScale,
            child: CommonContainer(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.commonOpacity(_isHolding ? 0.20 : 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.commonOpacity(_isHolding ? 0.35 : 0.20),
                  width: 1.0,
                ),
                boxShadow: _isHolding
                    ? [
                        BoxShadow(
                          color: color.commonOpacity(0.25),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: _isSending
                  ? RotationTransition(
                      turns: _sendingController,
                      child: Icon(Icons.sync_rounded, size: 23, color: color),
                    )
                  : Icon(widget.icon, size: 24, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final bool isHolding;

  _RingProgressPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.isHolding,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 4.0) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.0) {
      final sweepAngle = 2 * math.pi * progress;

      if (isHolding) {
        final glowPaint = Paint()
          ..color = color.commonOpacity(0.35)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 6.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          -math.pi / 2,
          sweepAngle,
          false,
          glowPaint,
        );
      }

      final progressPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.6;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.isHolding != isHolding;
  }
}
