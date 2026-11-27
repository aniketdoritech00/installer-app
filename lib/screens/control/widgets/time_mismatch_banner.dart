import 'package:di_cqur/core/helper/alarm_time_mismatch_notifier.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/sync_time/sync_time_screen.dart';
import 'package:intl/intl.dart';

/// A widget that displays a warning banner when a time mismatch is detected
/// between the control panel's clock and the mobile device's clock.
///
/// It updates continuously every second to display a live representation
/// of the time difference and provides an action button to navigate to
/// the time synchronization screen ([SyncTimeScreen]).
class TimeMismatchBanner extends StatefulWidget {
  /// The alarm time mismatch event details containing the panel alarm time,
  /// device time, and recorded difference in seconds.
  final AlarmTimeMismatchEvent mismatchEvent;

  /// The target phone number (SIM number) associated with the active panel.
  final String phoneNo;
  final bool compact;

  /// Creates a [TimeMismatchBanner] instance.
  const TimeMismatchBanner({
    super.key,
    required this.mismatchEvent,
    required this.phoneNo,
    this.compact = false,
  });

  @override
  State<TimeMismatchBanner> createState() => _TimeMismatchBannerState();
}

/// State implementation for [TimeMismatchBanner].
///
/// Manages a 1-second periodic [Timer] to recalculate and refresh
/// the live time mismatch counter on screen.
class _TimeMismatchBannerState extends State<TimeMismatchBanner> {
  /// Periodic timer to trigger UI rebuilds every second for live duration updates.
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Calculates the real-time difference in seconds between the device clock
  /// and panel clock by adding elapsed time since the mismatch event was created.
  int get _liveDifferenceSeconds {
    final now = DateTime.now();
    final elapsed = now.difference(widget.mismatchEvent.deviceTime).inSeconds;
    return (widget.mismatchEvent.differenceSeconds + elapsed).abs();
  }

  /// Formats [totalSeconds] into a human-readable duration string
  /// (e.g., "1d 2h 15m 30s").
  String _formatDuration(int totalSeconds) {
    if (totalSeconds <= 0) return '0s';

    final duration = Duration(seconds: totalSeconds.abs());
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    final List<String> parts = [];
    if (days > 0) parts.add('${days}d');
    if (hours > 0) parts.add('${hours}h');
    if (minutes > 0) parts.add('${minutes}m');
    if (seconds > 0 || parts.isEmpty) parts.add('${seconds}s');

    return parts.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final warningColors = colors;
    final dateTimeFormat = DateFormat('dd-MM-yyyy HH:mm:ss');
    final liveDiffSecs = _liveDifferenceSeconds;
    final formattedDiff = _formatDuration(liveDiffSecs);
    final nowTime = DateTime.now();

    if (!AlarmTimeMismatchNotifier.phonesMatch(
      widget.mismatchEvent.phone,
      widget.phoneNo,
    )) {
      return const SizedBox.shrink();
    }

    if (widget.compact) {
      return _buildCompactBanner(
        context,
        colors: colors,
        warningColors: warningColors,
        dateTimeFormat: dateTimeFormat,
        formattedDiff: formattedDiff,
      );
    }

    return CommonContainer(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: warningColors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: warningColors.primary.withValues(alpha: 0.6),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: warningColors.primary.withValues(alpha: 0.18),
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
              CommonContainer(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                decoration: BoxDecoration(
                  color: warningColors.primary.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_rounded,
                  color: warningColors.error,
                  size: 22,
                ),
              ),
              14.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panel Time Mismatch',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: warningColors.error,
                      ),
                    ),
                    Text(
                      'Panel differs by $formattedDiff',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        fontStyle: FontStyle.italic,
                        color: colors.error.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          16.verticalSpace,
          CommonContainer(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              children: [
                _buildMetricRow(
                  context,
                  icon: Icons.access_time_rounded,
                  label: 'Panel Alarm Time',
                  value: dateTimeFormat.format(widget.mismatchEvent.alarmTime),
                  valueColor: warningColors.primary,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    color: colors.outlineVariant.withValues(alpha: 0.2),
                  ),
                ),
                _buildMetricRow(
                  context,
                  icon: Icons.phone_android_rounded,
                  label: 'Device Wall Time',
                  value: dateTimeFormat.format(widget.mismatchEvent.deviceTime),
                  valueColor: colors.onSurface,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    color: colors.outlineVariant.withValues(alpha: 0.2),
                  ),
                ),
                _buildMetricRow(
                  context,
                  icon: Icons.schedule_rounded,
                  label: 'Current Time',
                  value: dateTimeFormat.format(nowTime),
                  valueColor: colors.primary,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    color: colors.outlineVariant.withValues(alpha: 0.2),
                  ),
                ),
                _buildMetricRow(
                  context,
                  icon: Icons.timer_off_rounded,
                  label: 'Time Difference',
                  value: formattedDiff,
                  valueColor: warningColors.primary,
                ),
              ],
            ),
          ),
          18.verticalSpace,
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SyncTimeScreen(
                      args: ScreenArgs(simNumber: widget.phoneNo),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.sync_rounded, size: 16),
              label: const Text(
                'Update Time & Sync Panel',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: warningColors.primary,
                foregroundColor: warningColors.onPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactBanner(
    BuildContext context, {
    required ColorScheme colors,
    required ColorScheme warningColors,
    required DateFormat dateTimeFormat,
    required String formattedDiff,
  }) {
    return CommonContainer(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warningColors.primaryContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: warningColors.primary.withValues(alpha: 0.6),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: warningColors.primary.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              5.horizontalSpace,
              Icon(Icons.warning_rounded, color: warningColors.error, size: 18),
              8.horizontalSpace,
              Expanded(
                child: Text(
                  'Panel Time Mismatch',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: warningColors.error,
                  ),
                ),
              ),
              CommonContainer(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  formattedDiff,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: warningColors.error,
                  ),
                ),
              ),
              5.horizontalSpace,
            ],
          ),
          8.verticalSpace,
          _buildCompactMetric(
            colors,
            label: 'Panel alarm',
            value: dateTimeFormat.format(widget.mismatchEvent.alarmTime),
            valueColor: warningColors.primary,
          ),
          4.verticalSpace,
          _buildCompactMetric(
            colors,
            label: 'Device time',
            value: dateTimeFormat.format(widget.mismatchEvent.deviceTime),
            valueColor: colors.onSurface,
          ),
          8.verticalSpace,
          SizedBox(
            width: double.infinity,
            height: 36,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SyncTimeScreen(
                      args: ScreenArgs(simNumber: widget.phoneNo),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.sync_rounded, size: 14),
              label: const Text(
                'Update Time & Sync Panel',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: warningColors.primary,
                foregroundColor: warningColors.onPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactMetric(
    ColorScheme colors, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return CommonContainer(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: colors.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color valueColor,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: colors.primary.withValues(alpha: 0.8)),
        10.horizontalSpace,
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
