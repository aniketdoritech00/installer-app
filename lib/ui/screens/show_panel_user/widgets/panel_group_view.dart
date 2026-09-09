import 'package:di_cqur/utils/app_exports.dart';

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
    final highlightColor = const Color(0xFF10B981); // Emerald Green

    return Padding(
      padding: 16.horizontal,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isHighlighted
              ? highlightColor.withAlpha(20)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isHighlighted
                ? highlightColor
                : theme.colorScheme.outline.commonOpacity(.15),
            width: isHighlighted ? 2.0 : 1.0,
          ),
          boxShadow: isHighlighted
              ? [
                  BoxShadow(
                    color: highlightColor.withAlpha(60),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  // Icon Avatar
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        colors: isHighlighted
                            ? [highlightColor, highlightColor.withAlpha(180)]
                            : [
                                theme.colorScheme.primary,
                                theme.colorScheme.primaryContainer,
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Icon(
                      isHighlighted ? Icons.bolt_rounded : Icons.groups_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  18.horizontalSpace,

                  // Tile Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                "Panel User Group $groupNo",
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (isHighlighted)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: highlightColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  "UPDATED",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        4.verticalSpace,
                        Text(
                          isHighlighted && updatedTime != null
                              ? "User $updatedUserIndex updated at $updatedTime"
                              : "Manage and configure up to 5 users in this group.",
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isHighlighted
                                ? highlightColor
                                : theme.colorScheme.onSurfaceVariant,
                            fontWeight: isHighlighted
                                ? FontWeight.w600
                                : FontWeight.normal,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
