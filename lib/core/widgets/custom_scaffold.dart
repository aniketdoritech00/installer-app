import 'package:di_cqur/core/widgets/common_app_bar.dart';
import 'package:di_cqur/core/widgets/common_container.dart';
import 'package:di_cqur/core/widgets/global_command_overlay.dart'
    as di_cqur_overlay;
import 'package:material_ui/material_ui.dart';

class CustomScaffold extends StatelessWidget {
  final String? title;
  final String? subtitle;

  final List<Widget>? actions;

  final bool showBackButton;
  final bool centerTitle;

  final VoidCallback? onBack;

  final Widget? body;

  final bool useSafeArea;

  final Color? backgroundColor;

  final Widget? floatingActionButton;

  final FloatingActionButtonLocation? floatingActionButtonLocation;

  final Widget? bottomNavigationBar;

  final Widget? bottomSheet;

  final Widget? drawer;

  final Widget? endDrawer;

  final bool resizeToAvoidBottomInset;

  final bool extendBody;

  final bool extendBodyBehindAppBar;

  final bool isLoading;

  final Widget? loadingWidget;

  final bool safeAreaTop;
  final bool safeAreaBottom;
  final bool safeAreaLeft;
  final bool safeAreaRight;
  final double? titleSpacing;
  final double? leadingWidth;

  const CustomScaffold({
    super.key,
    this.title,
    this.subtitle,
    this.actions,
    this.showBackButton = true,
    this.centerTitle = true,
    this.onBack,
    this.body,
    this.useSafeArea = true,
    this.backgroundColor,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.bottomSheet,
    this.drawer,
    this.endDrawer,
    this.resizeToAvoidBottomInset = true,
    this.extendBody = false,
    this.extendBodyBehindAppBar = false,
    this.isLoading = false,
    this.loadingWidget,
    this.safeAreaTop = true,
    this.safeAreaBottom = true,
    this.safeAreaLeft = true,
    this.safeAreaRight = true,
    this.titleSpacing = 0,
    this.leadingWidth,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: backgroundColor ?? colors.surface,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      extendBody: extendBody,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      appBar: title != null
          ? CommonAppBar(
              title: title!,
              subtitle: subtitle,
              actions: actions,
              centerTitle: centerTitle,
              onBack: onBack,
              backgroundColor: backgroundColor ?? colors.surface,
            )
          : null,
      drawer: drawer,
      endDrawer: endDrawer,
      body: _buildBody(context, colors),
      bottomNavigationBar: bottomNavigationBar,
      bottomSheet: bottomSheet,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
    );
  }

  Widget _buildBody(BuildContext context, ColorScheme colors) {
    Widget content = body ?? const SizedBox.shrink();

    if (useSafeArea) {
      content = SafeArea(
        top: safeAreaTop,
        bottom: safeAreaBottom,
        left: safeAreaLeft,
        right: safeAreaRight,
        child: content,
      );
    }

    final stack = Stack(
      children: [
        content,
        if (isLoading)
          Positioned.fill(
            child: CommonContainer(
              color: colors.scrim.withValues(alpha: 0.25),
              child: Center(
                child: loadingWidget ?? _buildDefaultLoader(colors),
              ),
            ),
          ),
      ],
    );

    return Column(
      children: [
        const di_cqur_overlay.GlobalCommandOverlay(),
        Expanded(child: stack),
      ],
    );
  }

  Widget _buildDefaultLoader(ColorScheme colors) {
    return CommonContainer(
      width: 58,
      height: 58,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CircularProgressIndicator(strokeWidth: 2.5, color: colors.primary),
    );
  }
}
