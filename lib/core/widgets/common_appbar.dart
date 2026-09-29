import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';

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
    this.showBackButton = false,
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

    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: backgroundColor ?? colors.surface,
      foregroundColor: textColor,
      elevation: elevation,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: kToolbarHeight,
      titleSpacing: 0,

      // Remove default AppBar title/leading/actions layout.
      title: null,
      leading: null,
      actions: null,

      flexibleSpace: _buildToolbar(context, textColor),
    );
  }

  Widget _buildToolbar(BuildContext context, Color color) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: kToolbarHeight,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // ----------------------------------------------------------
            // CENTER TITLE + SUBTITLE
            // ----------------------------------------------------------
            if (centerTitle)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: _getTitleHorizontalPadding(),
                      ),
                      child: _buildTitleContent(color),
                    ),
                  ),
                ),
              ),

            // ----------------------------------------------------------
            // LEFT SIDE - BACK BUTTON + LOGO
            // ----------------------------------------------------------
            if (showBackButton || showLogo)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: _buildLeading(context, color),
              ),

            // ----------------------------------------------------------
            // RIGHT SIDE - ACTIONS
            // ----------------------------------------------------------
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: _buildActions(color),
            ),

            // ----------------------------------------------------------
            // NON CENTER TITLE
            // ----------------------------------------------------------
            if (!centerTitle)
              Positioned(
                left: _getLeadingWidth(),
                right: _getActionsWidth(),
                top: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _buildTitleContent(color),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LEADING
  // ---------------------------------------------------------------------------

  Widget _buildLeading(BuildContext context, Color color) {
    return SizedBox(
      width: leadingWidth ?? _getLeadingWidth(),
      height: kToolbarHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Back Button
          if (showBackButton)
            SizedBox(
              width: 48,
              height: 48,
              child: IconButton(
                padding: EdgeInsets.zero,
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
            ),

          // Logo
          if (showLogo)
            Padding(
              padding: EdgeInsets.only(left: showBackButton ? 4 : 12, right: 8),
              child: _buildLogo(color),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LOGO
  // ---------------------------------------------------------------------------

  Widget _buildLogo(Color color) {
    return SizedBox(
      width: 90,
      child: CustomImageLoadWidget(
        imageUrl: AppAssets.digitalLogo1,
        height: 24,
        fit: BoxFit.contain,
        imageColor: color,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACTIONS
  // ---------------------------------------------------------------------------

  Widget _buildActions(Color color) {
    if (actions == null || actions!.isEmpty) {
      return const SizedBox(width: 8, height: kToolbarHeight);
    }

    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Row(mainAxisSize: MainAxisSize.min, children: actions!),
    );
  }

  // ---------------------------------------------------------------------------
  // TITLE + SUBTITLE
  // ---------------------------------------------------------------------------

  Widget _buildTitleContent(Color color) {
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;

    if (!hasSubtitle) {
      return _buildTitle(color);
    }

    return _buildTitleWithSubtitle(color);
  }

  Widget _buildTitle(Color color) {
    return SizedBox(
      height: kToolbarHeight,
      child: Center(
        child: MarqueeTextView(
          text: title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );
  }

  Widget _buildTitleWithSubtitle(Color color) {
    return SizedBox(
      height: kToolbarHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Title
          Flexible(
            child: MarqueeTextView(
              text: title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color,
                letterSpacing: -0.3,
              ),
            ),
          ),

          const SizedBox(height: 1),

          // Subtitle
          Flexible(
            child: MarqueeTextView(
              text: '($subtitle)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color.commonOpacity(0.65),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // WIDTH HELPERS
  // ---------------------------------------------------------------------------

  double _getLeadingWidth() {
    double width = 0;

    if (showBackButton) {
      width += 48;
    }

    if (showLogo) {
      width += 110;
    }

    return width;
  }

  double _getActionsWidth() {
    if (actions == null || actions!.isEmpty) {
      return 8;
    }

    // Approximate minimum space reserved for actions.
    return (actions!.length * 48) + 8;
  }

  double _getTitleHorizontalPadding() {
    final leftWidth = _getLeadingWidth();
    final rightWidth = _getActionsWidth();

    // Keep title away from both sides while allowing
    // Stack Center to remain exactly centered.
    return leftWidth > rightWidth ? leftWidth : rightWidth;
  }
}
