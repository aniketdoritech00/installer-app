import 'package:di_cqur/utils/app_exports.dart';

class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;

  final List<Widget>? actions;

  final bool showBackButton;
  final bool centerTitle;

  final VoidCallback? onBack;

  final Color? backgroundColor;
  final Color? foregroundColor;

  final double? elevation;

  const CommonAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBackButton = true,
    this.centerTitle = true,
    this.onBack,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final textColor = foregroundColor ?? colors.onSurface;

    return AppBar(
      automaticallyImplyLeading: false,

      backgroundColor: backgroundColor ?? colors.surface,

      foregroundColor: textColor,

      elevation: elevation,

      surfaceTintColor: Colors.transparent,

      centerTitle: centerTitle,

      leading: showBackButton ? _buildBackButton(context, textColor) : null,

      title: subtitle == null
          ? Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: textColor,
                letterSpacing: -0.3,
              ),
            )
          : _buildTitleWithSubtitle(textColor),

      actions: actions,
    );
  }

  Widget _buildBackButton(BuildContext context, Color color) {
    return IconButton(
      tooltip: 'Back',

      icon: Icon(Icons.arrow_back_rounded, color: color, size: 22),

      onPressed: () {
        HapticFeedback.lightImpact();

        if (onBack != null) {
          onBack!();
          return;
        }

        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      },
    );
  }

  Widget _buildTitleWithSubtitle(Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centerTitle
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: -0.3,
          ),
        ),
        2.verticalSpace,
        Text(
          subtitle!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: color.commonOpacity(0.65),
          ),
        ),
      ],
    );
  }
}
