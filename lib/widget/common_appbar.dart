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
    this.showBackButton = AppStrings.showBackButton,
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

    // Calculate width to fit both back button and logo
    double calcLeadingWidth = 0;
    if (showBackButton) calcLeadingWidth += 56;
    if (showLogo) calcLeadingWidth += 120; // Increased to prevent overflow
    if (showBackButton && showLogo) calcLeadingWidth += 8;

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: backgroundColor ?? colors.surface,
      foregroundColor: textColor,
      elevation: elevation,
      surfaceTintColor: Colors.transparent,
      centerTitle: centerTitle,
      leadingWidth: hasLeading ? (leadingWidth ?? calcLeadingWidth) : 0,
      titleSpacing: titleSpacing,
      leading: hasLeading ? _buildLeading(context, textColor) : null,
      title: subtitle == null
          ? _buildTitle(textColor)
          : _buildTitleWithSubtitle(textColor),
      actions: actions,
    );
  }

  Widget _buildLeading(BuildContext context, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showBackButton)
            IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: color, size: 24),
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
          if (showLogo)
            Flexible(
              child: Padding(
                padding: EdgeInsets.only(left: showBackButton ? 4.0 : 8.0),
                child: _buildLogo(color),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLogo(Color color) {
    return CustomImageLoadWidget(
      imageUrl: AppAssets.digitalsLogo1,
      height: 28, // Large logo as requested
      fit: BoxFit.contain,
      imageColor: color,
    );
  }

  Widget _buildTitle(Color color) {
    return MarqueeTextView(
      text: title,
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
        Flexible(
          child: MarqueeTextView(
            text: title,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          4.horizontalSpace,
          Flexible(
            child: MarqueeTextView(
              text: '( $subtitle )',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color.commonOpacity(0.65),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
