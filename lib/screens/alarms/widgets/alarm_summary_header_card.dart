import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_state.dart';

class AlarmSummaryHeaderCard extends StatelessWidget {
  final AlarmDevicesState state;

  const AlarmSummaryHeaderCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasActiveAlarms = state.totalActiveAlarms > 0;

    return CommonContainer(
      padding: const EdgeInsets.all(16),
      margin: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: hasActiveAlarms
            ? colors.errorContainer.commonOpacity(0.2)
            : colors.primaryContainer.commonOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasActiveAlarms
              ? colors.error.commonOpacity(0.4)
              : colors.primary.commonOpacity(0.2),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          CommonContainer(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: hasActiveAlarms
                  ? colors.error.commonOpacity(0.14)
                  : colors.primary.commonOpacity(0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              hasActiveAlarms
                  ? Icons.notifications_active_rounded
                  : Icons.shield_rounded,
              color: hasActiveAlarms ? colors.error : colors.primary,
              size: 24,
            ),
          ),
          14.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeTextView(
                  hasActiveAlarms
                      ? 'EMERGENCY ALERTS ACTIVE'
                      : 'SYSTEM PROTECTED & SECURE',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    letterSpacing: -0.2,
                    color: hasActiveAlarms ? colors.error : colors.primary,
                  ),
                ),
                4.verticalSpace,
                MarqueeTextView(
                  hasActiveAlarms
                      ? '${state.totalActiveAlarms} active alert${state.totalActiveAlarms > 1 ? 's' : ''} across ${state.totalActiveSitesCount} site${state.totalActiveSitesCount > 1 ? 's' : ''}'
                      : '${state.summaries.length} registered device${state.summaries.length > 1 ? 's' : ''} monitored',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          10.horizontalSpace,
          CommonContainer(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (hasActiveAlarms ? colors.error : Colors.green)
                  .commonOpacity(0.6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              hasActiveAlarms
                  ? '${state.totalActiveAlarms} ALARM${state.totalActiveAlarms > 1 ? 'S' : ''}'
                  : 'ALL CLEAR',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
