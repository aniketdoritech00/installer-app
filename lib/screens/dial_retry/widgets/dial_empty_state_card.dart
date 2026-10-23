import 'package:di_cqur/core/utils/app_exports.dart';

class DialEmptyStateCard extends StatelessWidget {
  final VoidCallback onFetchPressed;
  final bool isSyncing;

  const DialEmptyStateCard({
    super.key,
    required this.onFetchPressed,
    this.isSyncing = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.surface,
            colors.surfaceContainerLowest.commonOpacity(0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.32),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.commonOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary.commonOpacity(0.06),
                ),
              ),
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary.commonOpacity(0.12),
                  border: Border.all(
                    color: colors.primary.commonOpacity(0.2),
                    width: 1.5,
                  ),
                ),
              ),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.primary,
                      colors.primary.withValues(alpha: 0.82),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.commonOpacity(0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.dialpad_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ],
          ),
          16.verticalSpace,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.amber.shade700.commonOpacity(0.12),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.amber.shade700.commonOpacity(0.28),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.amber.shade800,
                  ),
                ),
                6.horizontalSpace,
                Text(
                  "INITIAL SETUP REQUIRED",
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: Colors.amber.shade800,
                  ),
                ),
              ],
            ),
          ),
          14.verticalSpace,
          Text(
            "No Initial Data",
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              letterSpacing: -0.2,
              color: colors.onSurface,
            ),
          ),
          8.verticalSpace,
          Text(
            "Panel dial count and retry policies have not been retrieved yet. Fetch live configuration from your security panel to view and customize settings.",
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              height: 1.45,
              color: colors.onSurfaceVariant,
            ),
          ),
          20.verticalSpace,
          Row(
            children: [
              Expanded(
                child: _buildBentoCard(
                  context: context,
                  icon: Icons.phone_forwarded_rounded,
                  accentColor: colors.primary,
                  title: "Dial Count",
                  description: "Emergency calls per user contact",
                  badge: "1 – 5 Calls",
                ),
              ),
              12.horizontalSpace,
              Expanded(
                child: _buildBentoCard(
                  context: context,
                  icon: Icons.replay_circle_filled_rounded,
                  accentColor: Colors.orange.shade700,
                  title: "Retry Count",
                  description: "Attempts for unreachable lines",
                  badge: "1 – 8 Retries",
                ),
              ),
            ],
          ),
          20.verticalSpace,
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.swipe_down_rounded,
                size: 14,
                color: colors.onSurfaceVariant.commonOpacity(0.7),
              ),
              6.horizontalSpace,
              Text(
                "You can also pull down anytime to refresh",
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurfaceVariant.commonOpacity(0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBentoCard({
    required BuildContext context,
    required IconData icon,
    required Color accentColor,
    required String title,
    required String description,
    required String badge,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.commonOpacity(0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.commonOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accentColor.commonOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 16),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor.commonOpacity(0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          10.verticalSpace,
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
          3.verticalSpace,
          Text(
            description,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: colors.onSurfaceVariant,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
