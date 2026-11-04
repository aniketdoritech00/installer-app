import 'package:di_cqur/core/utils/app_exports.dart';

class PanelGroupView extends StatefulWidget {
  final int groupNo;
  final bool isHighlighted;
  final String? updatedTime;
  final int? updatedUserIndex;
  final VoidCallback onTap;
  final VoidCallback onFetch;

  const PanelGroupView({
    super.key,
    required this.groupNo,
    required this.onTap,
    required this.onFetch,
    this.isHighlighted = false,
    this.updatedTime,
    this.updatedUserIndex,
  });

  @override
  State<PanelGroupView> createState() => _PanelGroupViewState();
}

class _PanelGroupViewState extends State<PanelGroupView> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlightColor = const Color(0xFF10B981);
    final scheme = theme.colorScheme;

    return Padding(
      padding: 16.horizontal,
      child: AnimatedScale(
        scale: _isPressed ? 0.978 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: widget.isHighlighted
                ? highlightColor.commonOpacity(0.08)
                : scheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isHighlighted
                  ? highlightColor
                  : scheme.outline.commonOpacity(0.12),
              width: widget.isHighlighted ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.isHighlighted
                    ? highlightColor.commonOpacity(0.15)
                    : Colors.black.commonOpacity(0.025),
                blurRadius: widget.isHighlighted ? 12 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onHighlightChanged: (highlighted) {
                if (_isPressed != highlighted) {
                  setState(() => _isPressed = highlighted);
                }
              },
              onTap: widget.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.isHighlighted
                            ? highlightColor
                            : scheme.primaryContainer,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        widget.groupNo.toString().padLeft(2, '0'),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: widget.isHighlighted
                              ? Colors.white
                              : scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    16.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                "Panel User Group ${widget.groupNo}",
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (widget.isHighlighted) ...[
                                8.horizontalSpace,
                                CommonContainer(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: highlightColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    "NEW",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          4.verticalSpace,
                          Text(
                            widget.updatedTime != null
                                ? "Updated at ${widget.updatedTime}"
                                : "Group of 5 Users",
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: widget.isHighlighted
                                  ? highlightColor
                                  : scheme.onSurfaceVariant,
                              fontWeight: widget.isHighlighted
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: widget.isHighlighted
                          ? highlightColor
                          : scheme.onSurfaceVariant.commonOpacity(0.4),
                    ),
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
