import 'package:di_cqur/core/utils/app_exports.dart';

enum AppButtonStyle { filled, outlined }

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double height;
  final double? width;
  final double borderRadius;
  final double fontSize;
  final FontWeight fontWeight;
  final bool isLoading;
  final int? totalSeconds;
  final int? remainingSeconds;
  final IconData? icon;
  final AppButtonStyle style;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.height = 58,
    this.width = double.infinity,
    this.borderRadius = 20,
    this.fontSize = 16,
    this.fontWeight = FontWeight.w900,
    this.isLoading = false,
    this.totalSeconds,
    this.remainingSeconds,
    this.icon,
    this.style = AppButtonStyle.filled,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activeColor = style == AppButtonStyle.filled
        ? (foregroundColor ?? colors.onPrimary)
        : (backgroundColor ?? colors.primary);

    Widget content;
    if (isLoading) {
      content = AppCircularProgressIndicator(
        size: 24,
        strokeWidth: 2.5,
        color: activeColor,
      );
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2),
            8.horizontalSpace,
          ],
          Text(
            text,
            style: TextStyle(
              fontWeight: fontWeight,
              fontSize: fontSize,
              letterSpacing: 0.5,
            ),
          ),
        ],
      );
    }

    return SizedBox(
      width: width,
      height: height,
      child: style == AppButtonStyle.filled
          ? FilledButton(
              onPressed: isLoading ? null : onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: backgroundColor ?? colors.primary,
                foregroundColor: foregroundColor ?? colors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                ),
                elevation: 0,
                padding: EdgeInsets.zero,
              ),
              child: content,
            )
          : OutlinedButton(
              onPressed: isLoading ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor:
                    foregroundColor ?? (backgroundColor ?? colors.primary),
                side: BorderSide(
                  color: foregroundColor ?? (backgroundColor ?? colors.primary),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                ),
                padding: EdgeInsets.zero,
              ),
              child: content,
            ),
    );
  }
}
