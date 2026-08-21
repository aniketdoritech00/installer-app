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
}) {
  final scheme = Theme.of(context).colorScheme;
  final color = primaryColor ?? scheme.primary;

  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Confirmation Dialog',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, __, ___) {
      return _ConfirmationDialog(
        title: title,
        message: message,
        okText: okText,
        cancelText: cancelText,
        icon: icon,
        color: color,
        showCancelButton: showCancelButton,
      );
    },
    transitionBuilder: (_, animation, __, child) {
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      );

      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curvedAnimation),
          child: child,
        ),
      );
    },
  );
}

class _ConfirmationDialog extends StatelessWidget {
  final String title;
  final String message;
  final String okText;
  final String cancelText;
  final IconData? icon;
  final Color color;
  final bool showCancelButton;

  const _ConfirmationDialog({
    required this.title,
    required this.message,
    required this.okText,
    required this.cancelText,
    required this.icon,
    required this.color,
    required this.showCancelButton,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final primaryButtonColor = color;
    final primaryLightColor = color.withValues(alpha: 0.10);

    final cancelColor = scheme.onSurfaceVariant;
    final cancelLightColor = scheme.surfaceContainerHighest.withValues(
      alpha: 0.55,
    );

    return AlertDialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      contentPadding: EdgeInsets.zero,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      content: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.fromLTRB(22, 24, 18, 16),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (icon != null) ...[
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: color.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Icon(icon, size: 30, color: color),
                    ),
                  ),
                  18.verticalSpace,
                ],

                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.35,
                    color: scheme.onSurface,
                  ),
                ),

                8.verticalSpace,

                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),

                24.verticalSpace,

                // Right aligned compact buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (showCancelButton) ...[
                      _DialogActionButton(
                        text: cancelText,
                        foregroundColor: cancelColor,
                        backgroundColor: cancelLightColor,
                        borderColor: scheme.outlineVariant.withValues(
                          alpha: 0.45,
                        ),
                        onPressed: () {
                          Navigator.of(context).pop(false);
                        },
                      ),
                      10.horizontalSpace,
                    ],
                    _DialogActionButton(
                      text: okText,
                      foregroundColor: primaryButtonColor,
                      backgroundColor: primaryLightColor,
                      borderColor: primaryButtonColor.withValues(alpha: 0.14),
                      onPressed: () {
                        Navigator.of(context).pop(true);
                      },
                      isPrimary: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DialogActionButton extends StatelessWidget {
  final String text;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onPressed;
  final bool isPrimary;

  const _DialogActionButton({
    required this.text,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onPressed,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        splashColor: foregroundColor.withValues(alpha: 0.12),
        highlightColor: foregroundColor.withValues(alpha: 0.06),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foregroundColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
