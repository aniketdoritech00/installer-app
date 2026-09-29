import 'package:di_cqur/core/utils/app_exports.dart';

class PanelGroupView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlightColor = const Color(0xFF10B981);
    final scheme = theme.colorScheme;

    return Padding(
      padding: 16.horizontal,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        decoration: BoxDecoration(
          color: isHighlighted
              ? highlightColor.commonOpacity(0.08)
              : scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isHighlighted
                ? highlightColor
                : scheme.outline.commonOpacity(0.12),
            width: isHighlighted ? 1.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isHighlighted
                  ? highlightColor.commonOpacity(0.15)
                  : Colors.black.commonOpacity(0.02),
              blurRadius: isHighlighted ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: isHighlighted
                        ? highlightColor
                        : scheme.primaryContainer,
                    child: Text(
                      groupNo.toString().padLeft(2, '0'),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isHighlighted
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
                              "Panel User Group $groupNo",
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (isHighlighted) ...[
                              8.horizontalSpace,
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: highlightColor,
                                  borderRadius: BorderRadius.circular(4),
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
                          updatedTime != null
                              ? "Updated at $updatedTime"
                              : "Group of 5 Users",
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isHighlighted
                                ? highlightColor
                                : scheme.onSurfaceVariant,
                            fontWeight: isHighlighted
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // IconButton(
                  //   onPressed: onFetch,
                  //   icon: Icon(
                  //     Icons.cloud_download_rounded,
                  //     color: scheme.primary,
                  //   ),
                  // ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
