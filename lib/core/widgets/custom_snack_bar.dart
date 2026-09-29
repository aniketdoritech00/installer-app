import 'dart:ui';
import 'package:di_cqur/core/utils/app_exports.dart';

enum SnackBarPosition { top, bottom }

enum SnackBarStatus { success, error, warning, info, neutral }

class CustomSnackBar {
  const CustomSnackBar._();

  static const Duration defaultDuration = Duration(seconds: 4);
  static SnackBarPosition defaultPosition = SnackBarPosition.top;

  // Track the currently showing top overlay so we can dismiss/replace it.
  static OverlayEntry? _topEntry;
  static Timer? _topTimer;

  static Color getStatusBackgroundColor(
    BuildContext context,
    SnackBarStatus status,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (status) {
      case SnackBarStatus.success:
        return isDark ? const Color(0xFF062214) : const Color(0xFFF0FDF4);
      case SnackBarStatus.error:
        return isDark ? const Color(0xFF2C1313) : const Color(0xFFFEF2F2);
      case SnackBarStatus.warning:
        return isDark ? const Color(0xFF2E220D) : const Color(0xFFFFFBEB);
      case SnackBarStatus.info:
        return isDark ? const Color(0xFF0A1929) : const Color(0xFFEFF6FF);
      case SnackBarStatus.neutral:
        return isDark
            ? const Color(0xFF1E293B)
            : Theme.of(context).colorScheme.surface;
    }
  }

  static Color getStatusColor(BuildContext context, SnackBarStatus status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (status) {
      case SnackBarStatus.success:
        return isDark ? const Color(0xFF34D399) : const Color(0xFF10B981);
      case SnackBarStatus.error:
        return isDark ? const Color(0xFFF87171) : const Color(0xFFEF4444);
      case SnackBarStatus.warning:
        return isDark ? const Color(0xFFFBBF24) : const Color(0xFFF59E0B);
      case SnackBarStatus.info:
        return isDark ? const Color(0xFF60A5FA) : const Color(0xFF3B82F6);
      case SnackBarStatus.neutral:
        return Theme.of(context).colorScheme.onSurface;
    }
  }

  static void show(
    BuildContext context, {
    required String message,
    String? title,
    SnackBarStatus status = SnackBarStatus.neutral,
    Duration duration = defaultDuration,
    SnackBarPosition? position,
    VoidCallback? onAction,
    String? actionLabel,
  }) {
    if (!context.mounted || message.trim().isEmpty) return;

    final activePosition = position ?? defaultPosition;
    final backgroundColor = getStatusBackgroundColor(context, status);
    final statusColor = getStatusColor(context, status);

    if (activePosition == SnackBarPosition.top) {
      _showTop(
        context,
        message: message,
        title: title,
        backgroundColor: backgroundColor,
        statusColor: statusColor,
        icon: _getIconForStatus(status),
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
      );
      return;
    }

    // Bottom position: ScaffoldMessenger's native anchoring works fine here,
    // no need for the fragile giant-margin trick.
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          dismissDirection: DismissDirection.down,
          duration: duration,
          padding: EdgeInsets.zero,
          margin: _calculateBottomMargin(context),
          content: _AnimatedSnackBarContent(
            message: message,
            title: title,
            backgroundColor: backgroundColor,
            statusColor: statusColor,
            icon: _getIconForStatus(status),
            actionLabel: actionLabel,
            onAction: onAction,
          ),
        ),
      );
  }

  /// Shows a top-anchored notification via [Overlay] instead of
  /// [ScaffoldMessenger]. This avoids the "Floating SnackBar presented off
  /// screen" assertion, which is triggered when a huge `margin.bottom` is
  /// used to fake a top position and the Scaffold's bottomNavigationBar/FAB
  /// reserve enough space to make the SnackBar's own content area too small.
  static void _showTop(
    BuildContext context, {
    required String message,
    String? title,
    required Color backgroundColor,
    required Color statusColor,
    required IconData icon,
    String? actionLabel,
    VoidCallback? onAction,
    required Duration duration,
  }) {
    // Dismiss any currently showing top notification first.
    _dismissTop();

    final overlay = Overlay.of(context, rootOverlay: true);

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) {
        // Read padding from the overlay's own context, not the caller's.
        // The caller's context may sit inside a SafeArea (common inside a
        // Scaffold body), which zeroes out padding.top for its descendants
        // via MediaQuery.removePadding — using it here would under-offset
        // the notification and let it hide behind the status bar/notch.
        final topPadding = MediaQuery.of(overlayContext).padding.top;
        final topOffset = topPadding > 0 ? topPadding + 12.0 : 24.0;

        return Positioned(
          top: topOffset,
          left: 16,
          right: 16,
          child: Material(
            color: Colors.transparent,
            child: _AnimatedSnackBarContent(
              message: message,
              title: title,
              backgroundColor: backgroundColor,
              statusColor: statusColor,
              icon: icon,
              actionLabel: actionLabel,
              onAction: () {
                onAction?.call();
                _dismissTop();
              },
            ),
          ),
        );
      },
    );

    _topEntry = entry;
    overlay.insert(entry);

    _topTimer = Timer(duration, _dismissTop);
  }

  static void _dismissTop() {
    _topTimer?.cancel();
    _topTimer = null;
    _topEntry?.remove();
    _topEntry = null;
  }

  static EdgeInsets _calculateBottomMargin(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final safeBottomMargin = bottomInset > 0 ? bottomInset + 16.0 : 24.0;
    return EdgeInsets.only(bottom: safeBottomMargin, left: 16, right: 16);
  }

  static IconData _getIconForStatus(SnackBarStatus status) {
    switch (status) {
      case SnackBarStatus.success:
        return Icons.check_circle_rounded;
      case SnackBarStatus.error:
        return Icons.error_rounded;
      case SnackBarStatus.warning:
        return Icons.warning_rounded;
      case SnackBarStatus.info:
        return Icons.info_rounded;
      case SnackBarStatus.neutral:
        return Icons.notifications_rounded;
    }
  }

  // Helper Methods...
  static void showSuccess(
    BuildContext context, {
    required String message,
    String? title = 'Success',
    SnackBarPosition? position,
  }) {
    show(
      context,
      title: title,
      message: message,
      status: SnackBarStatus.success,
      position: position,
    );
  }

  static void showError(
    BuildContext context, {
    String message = 'Something went wrong.',
    String? title = 'Error',
    SnackBarPosition? position,
  }) {
    show(
      context,
      title: title,
      message: message,
      status: SnackBarStatus.error,
      position: position,
    );
  }

  static void showWarning(
    BuildContext context, {
    required String message,
    String? title = 'Warning',
    SnackBarPosition? position,
  }) {
    show(
      context,
      title: title,
      message: message,
      status: SnackBarStatus.warning,
      position: position,
    );
  }

  static void showInfo(
    BuildContext context, {
    required String message,
    String? title = 'Info',
    SnackBarPosition? position,
  }) {
    show(
      context,
      title: title,
      message: message,
      status: SnackBarStatus.info,
      position: position,
    );
  }
}

class _AnimatedSnackBarContent extends StatefulWidget {
  final String message;
  final String? title;
  final Color backgroundColor;
  final Color statusColor;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _AnimatedSnackBarContent({
    required this.message,
    required this.backgroundColor,
    required this.statusColor,
    required this.icon,
    this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<_AnimatedSnackBarContent> createState() =>
      _AnimatedSnackBarContentState();
}

class _AnimatedSnackBarContentState extends State<_AnimatedSnackBarContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _containerScale;
  late final Animation<Offset> _containerSlide;
  late final Animation<double> _iconScale;
  late final Animation<double> _textFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _containerSlide =
        Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
          ),
        );
    _containerScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _iconScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.8, curve: Curves.easeOutBack),
      ),
    );

    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SlideTransition(
      position: _containerSlide,
      child: ScaleTransition(
        scale: _containerScale,
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: widget.backgroundColor.commonOpacity(
                    isDark ? 0.7 : 0.85,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: widget.statusColor.commonOpacity(
                      isDark ? 0.3 : 0.15,
                    ),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ScaleTransition(
                      scale: _iconScale,
                      child: _SnackBarIcon(
                        icon: widget.icon,
                        color: widget.statusColor,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: FadeTransition(
                        opacity: _textFade,
                        child: _SnackBarText(
                          title: widget.title,
                          message: widget.message,
                          color: widget.statusColor,
                        ),
                      ),
                    ),
                    if (widget.actionLabel != null) ...[
                      const SizedBox(width: 12),
                      FadeTransition(
                        opacity: _textFade,
                        child: _SnackBarAction(
                          label: widget.actionLabel!,
                          color: widget.statusColor,
                          onPressed: widget.onAction,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SnackBarIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _SnackBarIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [color.commonOpacity(0.2), color.commonOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: color.commonOpacity(0.2), width: 1),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _SnackBarText extends StatelessWidget {
  final String? title;
  final String message;
  final Color color;

  const _SnackBarText({required this.message, required this.color, this.title});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null && title!.trim().isNotEmpty) ...[
          Text(
            title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          message,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.4,
            color: textColor.commonOpacity(0.75),
          ),
        ),
      ],
    );
  }
}

class _SnackBarAction extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  const _SnackBarAction({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.commonOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onPressed,
          splashColor: color.commonOpacity(0.2),
          highlightColor: color.commonOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
