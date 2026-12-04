import 'package:di_cqur/core/utils/extensions.dart';
import 'package:di_cqur/core/widgets/common_container.dart';
import 'package:material_ui/material_ui.dart';

class CustomBottomSheet extends StatelessWidget {
  final Widget child;
  final VoidCallback? onClose;
  final bool showCloseButton;
  final bool showDragHandle;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  final Color? backgroundColor;

  const CustomBottomSheet({
    super.key,
    required this.child,
    this.onClose,
    this.showCloseButton = true,
    this.showDragHandle = true,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
  });

  /// Static helper method to display a bottom sheet with uniform styling across the app.
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    bool isScrollControlled = true,
    bool useRootNavigator = true,
    bool showCloseButton = true,
    bool showDragHandle = true,
    EdgeInsetsGeometry? padding,
    VoidCallback? onClose,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: useRootNavigator,
      isScrollControlled: isScrollControlled,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.commonOpacity(0.55),
      builder: (sheetContext) => CustomBottomSheet(
        onClose: onClose,
        showCloseButton: showCloseButton,
        showDragHandle: showDragHandle,
        padding: padding,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top Floating Bar on Transparent Overlay (Drag handle + Close button)
        if (showDragHandle || showCloseButton)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // Drag Handle
                if (showDragHandle)
                  CommonContainer(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.commonOpacity(0.85),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.commonOpacity(0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),

                // Close Button
                if (showCloseButton)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          if (onClose != null) {
                            onClose!();
                          } else {
                            Navigator.pop(context);
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: CommonContainer(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.commonOpacity(0.38),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.commonOpacity(0.22),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

        // Main Sheet Content Container
        CommonContainer(
          decoration: BoxDecoration(
            color: backgroundColor ?? colors.surface,
            borderRadius: borderRadius ??
                const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.commonOpacity(0.22),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          padding: padding ??
              EdgeInsets.fromLTRB(20, 20, 20, 24 + bottomPadding),
          child: child,
        ),
      ],
    );
  }
}
