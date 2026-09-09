import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/widget/custom_image_load.dart';

class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;

  final bool showBackButton;
  final bool showLogo;
  final bool centerTitle;

  final VoidCallback? onBack;

  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? elevation;

  final double? titleSpacing;
  final double? leadingWidth;

  const CommonAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBackButton = true,
    this.showLogo = true,
    this.centerTitle = true,
    this.onBack,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
    this.titleSpacing = 0,
    this.leadingWidth,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textColor = foregroundColor ?? colors.onSurface;

    final hasLeading = showBackButton || showLogo;

    final calculatedLeadingWidth =
        leadingWidth ??
        (showBackButton && showLogo
            ? 88
            : showBackButton
            ? 48
            : showLogo
            ? 48
            : 0);

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: backgroundColor ?? colors.surface,
      foregroundColor: textColor,
      elevation: elevation,
      surfaceTintColor: Colors.transparent,
      centerTitle: centerTitle,

      leadingWidth: hasLeading ? calculatedLeadingWidth : 0,

      titleSpacing: titleSpacing,

      leading: hasLeading ? _buildLeading(context, textColor) : null,

      title: subtitle == null
          ? _buildTitle(textColor)
          : _buildTitleWithSubtitle(textColor),

      actions: actions,
    );
  }

  Widget _buildLeading(BuildContext context, Color color) {
    return SizedBox(
      width: 60,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showBackButton) ...[
            16.horizontalSpace,
            SizedBox(
              width: 20,
              height: 40,
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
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
              ),
            ),
          ],

          if (showLogo) _buildLogo(),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return CustomImageLoadWidget(
      imageUrl: AppAssets.appBarLogo,
      width: 40,
      height: 40,
      fit: BoxFit.contain,
    );
  }

  Widget _buildTitle(Color color) {
    return Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _buildTitleWithSubtitle(Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: centerTitle
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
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
        4.horizontalSpace,
        Text(
          '( $subtitle )',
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
