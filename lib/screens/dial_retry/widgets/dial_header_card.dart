import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';

class DialHeaderCard extends StatelessWidget {
  final String siteName;
  final String simNumber;
  final SyncStatus syncStatus;

  const DialHeaderCard({
    super.key,
    required this.siteName,
    required this.simNumber,
    required this.syncStatus,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Color badgeColor = colors.primary;
    String badgeText = "READY";
    IconData badgeIcon = Icons.tune_rounded;

    if (syncStatus == SyncStatus.syncing) {
      badgeColor = Colors.orange.shade700;
      badgeText = "SYNCING";
      badgeIcon = Icons.sync_rounded;
    } else if (syncStatus == SyncStatus.updated) {
      badgeColor = Colors.teal;
      badgeText = "UPDATED";
      badgeIcon = Icons.verified_rounded;
    } else if (syncStatus == SyncStatus.failed) {
      badgeColor = colors.error;
      badgeText = "FAILED";
      badgeIcon = Icons.warning_amber_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.primaryContainer.commonOpacity(0.4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.phone_callback_rounded,
              color: colors.primary,
              size: 22,
            ),
          ),
          14.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  siteName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: colors.onSurface,
                  ),
                ),
                2.verticalSpace,
                Text(
                  "SIM: ${simNumber.isNotEmpty ? simNumber : 'N/A'}",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          8.horizontalSpace,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: badgeColor.commonOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: badgeColor.commonOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(badgeIcon, size: 12, color: badgeColor),
                5.horizontalSpace,
                Text(
                  badgeText,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 10.5,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
