import 'dart:ui';
import 'package:di_cqur/utils/app_exports.dart';

Future<bool?> showAppConfirmationDialog({
  required BuildContext context,
  String title = 'Confirmation',
  String message = 'Are you sure you want to proceed?',
  String cancelText = 'Cancel',
  String okText = 'Confirm',
  IconData? icon = Icons.help_outline_rounded,
  Color? primaryColor,
  bool showCancelButton = true,
  bool barrierDismissible = true,
  TextAlign messageAlign = TextAlign.center,
}) {
  final scheme = Theme.of(context).colorScheme;
  final color = primaryColor ?? scheme.primary;

  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Confirmation Dialog',
    barrierColor: Colors.black.withOpacity(0.4),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _ConfirmationDialog(
        title: title,
        message: message,
        okText: okText,
        cancelText: cancelText,
        icon: icon,
        color: color,
        showCancelButton: showCancelButton,
        barrierDismissible: barrierDismissible,
        messageAlign: messageAlign,
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curve = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      );

      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.0).animate(curve),
          child: child,
        ),
      );
    },
  );
}

class _ConfirmationDialog extends StatefulWidget {
  final String title;
  final String message;
  final String okText;
  final String cancelText;
  final IconData? icon;
  final Color color;
  final bool showCancelButton;
  final bool barrierDismissible;
  final TextAlign messageAlign;

  const _ConfirmationDialog({
    required this.title,
    required this.message,
    required this.okText,
    required this.cancelText,
    required this.icon,
    required this.color,
    required this.showCancelButton,
    required this.barrierDismissible,
    required this.messageAlign,
  });

  @override
  State<_ConfirmationDialog> createState() => _ConfirmationDialogState();
}

class _ConfirmationDialogState extends State<_ConfirmationDialog> {
  late bool _allowPop;

  @override
  void initState() {
    super.initState();
    _allowPop = widget.barrierDismissible;
  }

  void _handlePop(bool result) {
    if (!mounted) return;
    setState(() {
      _allowPop = true;
    });
    Navigator.of(context, rootNavigator: true).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // Block hardware Back button if barrierDismissible is false
      },
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380),
                padding: const EdgeInsets.fromLTRB(24, 24, 20, 16),
                decoration: BoxDecoration(
                  color: isDark
                      ? scheme.surface.commonOpacity(0.88)
                      : Colors.white.commonOpacity(0.94),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark
                      ? Colors.white.commonOpacity(0.1)
                      : scheme.outlineVariant.commonOpacity(0.3),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: widget.messageAlign == TextAlign.center
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      if (widget.icon != null) ...[
                        Align(
                          alignment: Alignment.center,
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: widget.color.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(widget.icon, size: 28, color: widget.color),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      Align(
                        alignment: Alignment.center,
                        child: Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.message,
                        textAlign: widget.messageAlign,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.5,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (widget.showCancelButton) ...[
                            _CompactButton(
                              text: widget.cancelText,
                              onPressed: () => _handlePop(false),
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                          ],
                          _CompactButton(
                            text: widget.okText,
                            onPressed: () => _handlePop(true),
                            color: widget.color,
                            isPrimary: true,
                          ),
                        ],
                      ),
                    ],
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

class _CompactButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final Color color;
  final bool isPrimary;

  const _CompactButton({
    required this.text,
    required this.onPressed,
    required this.color,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isPrimary ? color.commonOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isPrimary ? color.commonOpacity(0.2) : Colors.transparent,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
