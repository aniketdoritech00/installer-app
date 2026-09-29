import 'dart:async';
import 'package:flutter/material.dart';
import 'package:di_cqur/core/utils/app_exports.dart';

enum SnackType {
  success,
  error,
  warning,
  info,
}

class AppSnackBar {
  static OverlayEntry? _overlayEntry;

  static void show(
      BuildContext context, {
        required String message,
        SnackType type = SnackType.success,
        Duration duration = const Duration(seconds: 3),
      }) {
    _overlayEntry?.remove();

    final colors = _getColors(context, type);
    final icon = _getIcon(type);

    _overlayEntry = OverlayEntry(
      builder: (context) => _TopSnackBar(
        message: message,
        icon: icon,
        backgroundColor: colors,
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);

    Timer(duration, () {
      _overlayEntry?.remove();
      _overlayEntry = null;
    });
  }

  static Color _getColors(BuildContext context, SnackType type) {
    switch (type) {
      case SnackType.success:
        return Colors.green;
      case SnackType.error:
        return Colors.red;
      case SnackType.warning:
        return Colors.orange;
      case SnackType.info:
        return Theme.of(context).colorScheme.primary;
    }
  }

  static IconData _getIcon(SnackType type) {
    switch (type) {
      case SnackType.success:
        return Icons.check_circle_rounded;
      case SnackType.error:
        return Icons.cancel_rounded;
      case SnackType.warning:
        return Icons.warning_amber_rounded;
      case SnackType.info:
        return Icons.info_rounded;
    }
  }
}

class _TopSnackBar extends StatefulWidget {
  final String message;
  final IconData icon;
  final Color backgroundColor;

  const _TopSnackBar({
    required this.message,
    required this.icon,
    required this.backgroundColor,
  });

  @override
  State<_TopSnackBar> createState() => _TopSnackBarState();
}

class _TopSnackBarState extends State<_TopSnackBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final Animation<Offset> animation;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    animation = Tween(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: controller,
      curve: Curves.easeOutBack,
    ));

    controller.forward();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: SlideTransition(
          position: animation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: widget.backgroundColor.commonOpacity(.35),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    widget.icon,
                    color: Colors.white,
                    size: 28,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      widget.message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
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
  }
}