import 'dart:async';

import 'package:di_cqur/utils/app_exports.dart';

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

  @override
  State<HoldActionButton> createState() => _HoldActionButtonState();
}

class _HoldActionButtonState extends State<HoldActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Timer? _holdTimer;

  bool _isHolding = false;
  bool _isSending = false;

  Offset? _startPosition;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.holdDuration,
    );
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startHold(Offset position) {
    if (_isHolding || _isSending) return;

    _startPosition = position;

    _holdTimer?.cancel();

    HapticFeedback.mediumImpact();

    setState(() {
      _isHolding = true;
    });

    _controller
      ..stop()
      ..reset()
      ..forward();

    _holdTimer = Timer(widget.holdDuration, () {
      if (!mounted) return;

      if (_isHolding && !_isSending) {
        _completeAction();
      }
    });
  }

  void _handleMove(Offset currentPosition) {
    if (!_isHolding || _startPosition == null || _isSending) {
      return;
    }

    final distance = (currentPosition - _startPosition!).distance;

    if (distance > widget.movementTolerance) {
      _cancelHold();
    }
  }

  void _handleRelease() {
    if (!_isHolding || _isSending) return;

    _cancelHold();
  }

  void _cancelHold() {
    if (!_isHolding || _isSending) return;

    _holdTimer?.cancel();
    _holdTimer = null;

    _controller
      ..stop()
      ..reset();

    _startPosition = null;

    if (!mounted) return;

    setState(() {
      _isHolding = false;
    });

    HapticFeedback.lightImpact();
  }

  Future<void> _completeAction() async {
    if (!mounted || _isSending) return;

    _holdTimer?.cancel();
    _holdTimer = null;

    _startPosition = null;

    _controller
      ..stop()
      ..value = 1.0;

    setState(() {
      _isHolding = false;
      _isSending = true;
    });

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
    _holdTimer?.cancel();
    _holdTimer = null;

    _startPosition = null;

    _controller
      ..stop()
      ..reset();

    if (!mounted) return;

    setState(() {
      _isHolding = false;
      _isSending = false;
    });
  }

  String _title(double progress) {
    if (_isSending) {
      return widget.sendingTitle;
    }

    if (_isHolding) {
      final remaining =
          widget.holdDuration.inMilliseconds -
          (progress * widget.holdDuration.inMilliseconds);

      return 'Hold ${(remaining / 1000).ceil()}s';
    }

    return widget.title;
  }

  String _subtitle() {
    if (_isSending) {
      return widget.sendingSubtitle;
    }

    if (_isHolding) {
      return widget.holdingSubtitle;
    }

    return widget.idleSubtitle;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = _controller.value;

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            _startHold(event.position);
          },
          onPointerMove: (event) {
            _handleMove(event.position);
          },
          onPointerUp: (_) {
            _handleRelease();
          },
          onPointerCancel: (_) {
            _handleRelease();
          },
          child: AnimatedScale(
            scale: _isHolding ? 0.97 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: Container(
              height: 148,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _isSending
                      ? Colors.orange.commonOpacity(0.35)
                      : widget.color.commonOpacity(0.28),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _isSending
                        ? Colors.orange.commonOpacity(0.08)
                        : widget.color.commonOpacity(_isHolding ? 0.14 : 0.06),
                    blurRadius: _isHolding ? 20 : 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    if (_isHolding)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: progress,
                          widthFactor: 1,
                          child: Container(
                            color: widget.color.commonOpacity(0.07),
                          ),
                        ),
                      ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildIcon(progress: progress),
                          const SizedBox(height: 9),
                          Text(
                            _title(progress),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _isSending
                                  ? Colors.orange
                                  : colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _subtitle(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildIcon({required double progress}) {
    final colors = Theme.of(context).colorScheme;

    final iconColor = _isSending ? Colors.orange : widget.color;

    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(
              value: _isHolding ? progress : 0,
              strokeWidth: 3.5,
              backgroundColor: widget.color.commonOpacity(0.08),
              valueColor: AlwaysStoppedAnimation<Color>(widget.color),
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.commonOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isSending ? Icons.send_rounded : widget.icon,
              size: 23,
              color: iconColor,
            ),
          ),
        ],
      ),
    );
  }
}
