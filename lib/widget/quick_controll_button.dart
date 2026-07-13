import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class QuickControlButton extends StatefulWidget {
  final String? label;
  final IconData? icon;
  final Color? color;
  final VoidCallback? onPressed;
  final bool isActive;
  final bool isSmall;
  final bool showLabel;
  final bool enableHapticFeedback;

  const QuickControlButton({
    super.key,
    this.label,
    this.icon,
    this.color,
    this.onPressed,
    this.isActive = false,
    this.isSmall = false,
    this.showLabel = true,
    this.enableHapticFeedback = true,
  });

  @override
  State<QuickControlButton> createState() => _QuickControlButtonState();
}

class _QuickControlButtonState extends State<QuickControlButton>
    with TickerProviderStateMixin { // Changed from SingleTickerProviderStateMixin
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _shadowAnimation;
  bool _isPressed = false;
  bool _isHovered = false;

  // Ripple effect
  late AnimationController _rippleController;
  late Animation<double> _rippleAnimation;
  Offset? _tapPosition;

  @override
  void initState() {
    super.initState();

    // Main animation controller
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _shadowAnimation = Tween<double>(begin: 10.0, end: 4.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    // Ripple animation controller
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _rippleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _rippleController,
        curve: Curves.easeOut,
      ),
    );

    _rippleController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _rippleController.reset();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.onPressed == null) return;

    // Haptic feedback
    if (widget.enableHapticFeedback) {
      HapticFeedback.lightImpact();
    }

    setState(() {
      _isPressed = true;
      _tapPosition = details.localPosition;
    });

    _animationController.forward();
    _rippleController.forward(from: 0.0);
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.onPressed == null) return;

    setState(() {
      _isPressed = false;
    });

    _animationController.reverse();
  }

  void _onTapCancel() {
    if (widget.onPressed == null) return;

    setState(() {
      _isPressed = false;
    });

    _animationController.reverse();
    _rippleController.reset();
  }

  void _onTap() {
    if (widget.onPressed == null) return;

    widget.onPressed!();

    // Success haptic feedback on tap
    if (widget.enableHapticFeedback) {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = widget.color ?? theme.colorScheme.primary;
    final buttonSize = widget.isSmall ? 60.0 : 80.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTapDown: widget.onPressed != null ? _onTapDown : null,
            onTapUp: widget.onPressed != null ? _onTapUp : null,
            onTapCancel: widget.onPressed != null ? _onTapCancel : null,
            onTap: widget.onPressed != null ? _onTap : null,
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Container(
                    width: buttonSize,
                    height: buttonSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.isActive
                            ? primaryColor
                            : _isHovered
                            ? primaryColor.withOpacity(0.5)
                            : Colors.grey[300]!,
                        width: widget.isActive ? 2 : (_isHovered ? 1.5 : 1),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                            _isPressed ? 0.05 : (_isHovered ? 0.15 : 0.1),
                          ),
                          blurRadius: _shadowAnimation.value,
                          offset: _isPressed
                              ? const Offset(0, 2)
                              : Offset(0, _isHovered ? 6 : 4),
                          spreadRadius: 0,
                        ),
                        if (widget.isActive && !_isPressed)
                          BoxShadow(
                            color: primaryColor.withOpacity(0.3),
                            blurRadius: _isHovered ? 20 : 15,
                            offset: const Offset(0, 0),
                            spreadRadius: 0,
                          ),
                      ],
                      gradient: _getGradient(primaryColor),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Ripple effect
                        if (_tapPosition != null)
                          AnimatedBuilder(
                            animation: _rippleAnimation,
                            builder: (context, child) {
                              return ClipOval(
                                child: Container(
                                  width: buttonSize,
                                  height: buttonSize,
                                  child: CustomPaint(
                                    painter: RipplePainter(
                                      position: _tapPosition!,
                                      radius: _rippleAnimation.value * (buttonSize / 2),
                                      color: widget.isActive
                                          ? primaryColor.withOpacity(0.3)
                                          : primaryColor.withOpacity(0.2),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),

                        // Icon
                        Icon(
                          widget.icon ?? Icons.sync,
                          size: widget.isSmall ? 30 : 40,
                          color: widget.isActive
                              ? primaryColor
                              : _isHovered
                              ? primaryColor.withOpacity(0.8)
                              : Colors.grey[600],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Label
          if (widget.showLabel && widget.label != null) ...[
            const SizedBox(height: 8),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                _isHovered ? FontWeight.w600 : FontWeight.w500,
                color: _isPressed
                    ? primaryColor
                    : widget.isActive
                    ? primaryColor
                    : _isHovered
                    ? primaryColor.withOpacity(0.8)
                    : Colors.grey[700],
              ),
              child: Text(widget.label!),
            ),
          ],
        ],
      ),
    );
  }

  LinearGradient _getGradient(Color primaryColor) {
    if (_isPressed) {
      return LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withOpacity(0.9),
          Colors.grey[200]!,
        ],
      );
    } else if (widget.isActive) {
      return LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: _isHovered
            ? [
          primaryColor.withOpacity(0.1),
          primaryColor.withOpacity(0.25),
        ]
            : [
          primaryColor.withOpacity(0.05),
          primaryColor.withOpacity(0.15),
        ],
      );
    } else {
      return LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: _isHovered
            ? [
          Colors.white,
          Colors.grey[100]!,
        ]
            : [
          Colors.white,
          Colors.grey[50]!,
        ],
      );
    }
  }
}

// Custom painter for ripple effect
class RipplePainter extends CustomPainter {
  final Offset position;
  final double radius;
  final Color color;

  RipplePainter({
    required this.position,
    required this.radius,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawCircle(position, radius, paint);
  }

  @override
  bool shouldRepaint(covariant RipplePainter oldDelegate) {
    return oldDelegate.radius != radius ||
        oldDelegate.position != position ||
        oldDelegate.color != color;
  }
}


// import 'package:flutter/material.dart';
//
// class QuickControlButton extends StatefulWidget {
//   final String? label;
//   final IconData? icon;
//   final Color? color;
//   final VoidCallback? onPressed;
//   final bool isActive;
//   final bool isSmall;
//   final bool showLabel;
//
//   const QuickControlButton({
//     super.key,
//     this.label,
//     this.icon,
//     this.color,
//     this.onPressed,
//     this.isActive = false,
//     this.isSmall = false,
//     this.showLabel = true,
//   });
//
//   @override
//   State<QuickControlButton> createState() => _QuickControlButtonState();
// }
//
// class _QuickControlButtonState extends State<QuickControlButton> with SingleTickerProviderStateMixin {
//   late AnimationController _animationController;
//   late Animation<double> _scaleAnimation;
//   late Animation<double> _shadowAnimation;
//   bool _isPressed = false;
//
//   @override
//   void initState() {
//     super.initState();
//     _animationController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1000),
//     );
//
//     _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
//       CurvedAnimation(
//         parent: _animationController,
//         curve: Curves.easeInOut,
//       ),
//     );
//
//     _shadowAnimation = Tween<double>(begin: 10.0, end: 4.0).animate(
//       CurvedAnimation(
//         parent: _animationController,
//         curve: Curves.easeInOut,
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _animationController.dispose();
//     super.dispose();
//   }
//
//   void _onTapDown(TapDownDetails details) {
//     setState(() {
//       _isPressed = true;
//     });
//     _animationController.forward();
//   }
//
//   void _onTapUp(TapUpDetails details) {
//     setState(() {
//       _isPressed = false;
//     });
//     _animationController.reverse();
//   }
//
//   void _onTapCancel() {
//     setState(() {
//       _isPressed = false;
//     });
//     _animationController.reverse();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final primaryColor = widget.color ?? theme.colorScheme.primary;
//
//     return MouseRegion(
//       cursor: SystemMouseCursors.click,
//       child: Column(
//         children: [
//           GestureDetector(
//             onTapDown: widget.onPressed != null ? _onTapDown : null,
//             onTapUp: widget.onPressed != null ? _onTapUp : null,
//             onTapCancel: widget.onPressed != null ? _onTapCancel : null,
//             onTap: widget.onPressed,
//             child: AnimatedBuilder(
//               animation: _animationController,
//               builder: (context, child) {
//                 return Transform.scale(
//                   scale: _scaleAnimation.value,
//                   child: Container(
//                     width: widget.isSmall ? 60 : 80,
//                     height: widget.isSmall ? 60 : 80,
//                     decoration: BoxDecoration(
//                       color: _isPressed
//                           ? primaryColor.withOpacity(0.1)
//                           : widget.isActive
//                           ? primaryColor.withOpacity(0.15)
//                           : Colors.white,
//                       shape: BoxShape.circle,
//                       border: Border.all(
//                         color: widget.isActive
//                             ? primaryColor
//                             : Colors.grey[300]!,
//                         width: widget.isActive ? 2 : 1,
//                       ),
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withOpacity(_isPressed ? 0.05 : 0.1),
//                           blurRadius: _shadowAnimation.value,
//                           offset: _isPressed
//                               ? const Offset(0, 2)
//                               : const Offset(0, 4),
//                           spreadRadius: 0,
//                         ),
//                         if (widget.isActive && !_isPressed)
//                           BoxShadow(
//                             color: primaryColor.withOpacity(0.3),
//                             blurRadius: 15,
//                             offset: const Offset(0, 0),
//                             spreadRadius: 0,
//                           ),
//                       ],
//                       gradient: _isPressed
//                           ? LinearGradient(
//                         begin: Alignment.topCenter,
//                         end: Alignment.bottomCenter,
//                         colors: [
//                           Colors.white.withOpacity(0.9),
//                           Colors.grey[100]!,
//                         ],
//                       )
//                           : widget.isActive
//                           ? LinearGradient(
//                         begin: Alignment.topCenter,
//                         end: Alignment.bottomCenter,
//                         colors: [
//                           primaryColor.withOpacity(0.05),
//                           primaryColor.withOpacity(0.15),
//                         ],
//                       )
//                           : LinearGradient(
//                         begin: Alignment.topCenter,
//                         end: Alignment.bottomCenter,
//                         colors: [
//                           Colors.white,
//                           Colors.grey[50]!,
//                         ],
//                       ),
//                     ),
//                     child: Center(
//                       child: Icon(
//                         widget.icon ?? Icons.power_settings_new,
//                         size: widget.isSmall ? 24 : 32,
//                         color: widget.isActive
//                             ? primaryColor
//                             : Colors.grey[600],
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ),
//           if (widget.showLabel && widget.label != null) ...[
//             const SizedBox(height: 8),
//             AnimatedDefaultTextStyle(
//               duration: const Duration(milliseconds: 200),
//               style: TextStyle(
//                 fontSize: 12,
//                 fontWeight: FontWeight.w500,
//                 color: _isPressed
//                     ? primaryColor
//                     : widget.isActive
//                     ? primaryColor
//                     : Colors.grey[700],
//               ),
//               child: Text(widget.label!),
//             ),
//           ],
//         ],
//       ),
//     );
//   }
// }