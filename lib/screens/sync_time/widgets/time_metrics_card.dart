import 'package:di_cqur/core/services/trusted_clock_service.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:intl/intl.dart';

class TimeMetricsCard extends StatelessWidget {
  final TrustedTimeResult? trustedResult;
  final DateTime currentTime;

  const TimeMetricsCard({
    super.key,
    required this.trustedResult,
    required this.currentTime,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
                Icon(Icons.shield_rounded, size: 18, color: colors.primary),
                8.horizontalSpace,
                Text(
                  'TRUSTED TIME METRICS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            16.verticalSpace,
            _buildStatusRow(
              context,
              icon: Icons.verified_rounded,
              title: 'Verification Status',
              value: trustedResult?.statusDisplay ?? 'Verifying...',
              valueColor: _getStatusColor(trustedResult?.status),
            ),

            10.verticalSpace,
            _buildStatusRow(
              context,
              icon: Icons.phone_android_rounded,
              title: 'Device Wall Time',
              value: timeFormat.format(currentTime),
            ),

            10.verticalSpace,
            _buildStatusRow(
              context,
              icon: Icons.timer_rounded,
              title: 'Time Difference',
              value: '${trustedResult?.differenceSeconds ?? 0} seconds',
            ),

            10.verticalSpace,
            _buildStatusRow(
              context,
              icon: Icons.wifi_rounded,
              title: 'Network Status',
              value: (trustedResult?.isOnline ?? true)
                  ? 'Online (Connected)'
                  : 'Offline',
              valueColor: (trustedResult?.isOnline ?? true)
                  ? colors.primary
                  : colors.onSurfaceVariant,
            ),
            10.verticalSpace,
            _buildStatusRow(
              context,
              icon: Icons.sync_rounded,
              title: 'Last NTP Sync',
              value: trustedResult?.lastSuccessfulSync != null
                  ? DateFormat(
                      'dd-MM-yyyy HH:mm:ss',
                    ).format(trustedResult!.lastSuccessfulSync!)
                  : 'Never',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    Color? valueColor,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        CommonContainer(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 13, color: colors.primary),
        ),
        5.horizontalSpace,
        Expanded(
          child: CommonContainer(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(ClockVerificationStatus? status) {
    switch (status) {
      case ClockVerificationStatus.verified:
        return Colors.green;
      case ClockVerificationStatus.offlineEstimate:
        return Colors.blue;
      case ClockVerificationStatus.timeMismatch:
        return Colors.red;
      case ClockVerificationStatus.timeNotVerified:
      default:
        return Colors.orange;
    }
  }
}
