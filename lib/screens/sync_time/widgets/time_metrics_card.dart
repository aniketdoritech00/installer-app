import 'package:di_cqur/core/services/trusted_clock_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:intl/intl.dart';

class TimeMetricsCard extends StatelessWidget {
  final TrustedTimeResult? trustedResult;
  final DateTime currentTime;
  final bool isSyncing;
  final VoidCallback onSync;

  const TimeMetricsCard({
    super.key,
    required this.trustedResult,
    required this.currentTime,
    required this.isSyncing,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme
        .of(context)
        .colorScheme;
    final timeFormat = DateFormat('HH:mm:ss');

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: CommonContainer(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.4),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.schedule_rounded,
                    size: 20,
                    color: colors.primary,
                  ),
                ),
                10.horizontalSpace,
                Expanded(
                  child: Text(
                    'Device time',
                    style: Theme
                        .of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trustedResult != null)
                  _buildStatusBadge(context, trustedResult!),
              ],
            ),
            16.verticalSpace,
            _buildTimeTile(
              context,
              label: 'Current device time',
              time: currentTime,
              icon: Icons.phone_android_rounded,
              timeFormat: timeFormat,
            ),

            if (isSyncing ||
                (trustedResult?.status != ClockVerificationStatus.verified &&
                    (trustedResult?.differenceSeconds ?? 0) != 0)) ...[
              12.verticalSpace,
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.compare_arrows_rounded,
                      size: 18,
                      color: colors.primary,
                    ),
                    8.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Clock difference',
                            style: Theme
                                .of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                          2.verticalSpace,
                          Text(
                            trustedResult == null
                                ? 'Not checked yet'
                                : _formatDifference(
                              trustedResult!.differenceSeconds,
                            ),
                            style: Theme
                                .of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    8.horizontalSpace,
                    CommandGlassButton(
                      icon: Icons.sync_rounded,
                      label: isSyncing ? 'Syncing…' : 'Sync time',
                      onPressed: isSyncing ? null : onSync,
                      loading: isSyncing,
                      size: GlassButtonSize.small,
                      tooltip: 'Sync time online',
                    ),
                  ],
                ),
              ),
            ],
            12.verticalSpace,
            Row(
              children: [
                Icon(
                  trustedResult?.isOnline == true
                      ? Icons.wifi_rounded
                      : Icons.wifi_off_rounded,
                  size: 16,
                  color: trustedResult?.isOnline == true
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),
                6.horizontalSpace,
                Expanded(
                  child: Text(
                    trustedResult == null
                        ? 'Sync to check the time'
                        : !trustedResult!.isOnline
                        ? 'You’re offline. Showing the last saved time.'
                        : trustedResult!.status ==
                        ClockVerificationStatus.verified
                        ? 'Time is verified and up to date.'
                        : 'You’re online. Time verification is still needed.',
                    style: Theme
                        .of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(ClockVerificationStatus status) {
    switch (status) {
      case ClockVerificationStatus.verified:
        return 'Verified';
      case ClockVerificationStatus.offlineEstimate:
        return 'Saved estimate';
      case ClockVerificationStatus.timeMismatch:
        return 'Needs attention';
      case ClockVerificationStatus.timeNotVerified:
        return 'Not verified';
    }
  }

  String _formatDifference(int differenceSeconds) {
    final seconds = differenceSeconds.abs();
    if (seconds < 60) return '$seconds sec';
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    if (remainingSeconds == 0) return '$minutes min';
    return '$minutes min $remainingSeconds sec';
  }

  Widget _buildStatusBadge(BuildContext context, TrustedTimeResult result) {
    final colors = Theme
        .of(context)
        .colorScheme;
    final badgeColor = switch (result.status) {
      ClockVerificationStatus.verified => colors.primary,
      ClockVerificationStatus.timeMismatch => colors.error,
      ClockVerificationStatus.offlineEstimate => colors.tertiary,
      ClockVerificationStatus.timeNotVerified => colors.onSurfaceVariant,
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            result.status == ClockVerificationStatus.verified
                ? Icons.verified_rounded
                : Icons.info_outline_rounded,
            size: 14,
            color: badgeColor,
          ),
          5.horizontalSpace,
          Text(
            _statusLabel(result.status),
            style: Theme
                .of(context)
                .textTheme
                .labelSmall
                ?.copyWith(
              color: badgeColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeTile(BuildContext context, {
    required String label,
    required DateTime? time,
    required IconData icon,
    required DateFormat timeFormat,
  }) {
    final colors = Theme
        .of(context)
        .colorScheme;
    return CommonContainer(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: colors.primary),
              6.horizontalSpace,
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme
                      .of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          10.verticalSpace,
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) =>
                FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
            child: Text(
              time == null ? '--:--:--' : timeFormat.format(time),
              key: ValueKey(
                time == null ? 'not-synced' : timeFormat.format(time),
              ),
              maxLines: 1,
              softWrap: false,
              style: Theme
                  .of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          4.verticalSpace,
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              time == null
                  ? 'Sync to load time'
                  : DateFormat('EEE, d MMM').format(time),
              key: ValueKey(
                time == null
                    ? 'not-synced'
                    : DateFormat('EEE, d MMM').format(time),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme
                  .of(
                context,
              )
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
