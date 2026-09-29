import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/screens/alarms/models/site_alarm_summary.dart';

class AlarmDevicesCard extends StatefulWidget {
  final SiteAlarmSummary summary;
  final VoidCallback onTap;

  const AlarmDevicesCard({
    super.key,
    required this.summary,
    required this.onTap,
  });

  @override
  State<AlarmDevicesCard> createState() => _AlarmDevicesCardState();
}

class _AlarmDevicesCardState extends State<AlarmDevicesCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.summary.hasActiveAlarm) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AlarmDevicesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.summary.hasActiveAlarm && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.summary.hasActiveAlarm && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final summary = widget.summary;
    final site = summary.site;
    final isAlarmActive = summary.hasActiveAlarm;

    final cardBgColor = isAlarmActive
        ? colors.errorContainer.commonOpacity(0.25)
        : colors.surface;

    final borderColor = isAlarmActive
        ? colors.error.commonOpacity(0.7)
        : colors.outlineVariant.commonOpacity(0.35);

    return Container(
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: borderColor,
          width: isAlarmActive ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isAlarmActive
                ? colors.error.commonOpacity(0.18)
                : Colors.black.commonOpacity(0.02),
            blurRadius: isAlarmActive ? 16 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.mediumImpact();
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isAlarmActive) _buildEmergencyBanner(colors),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIconBadge(colors, isAlarmActive),
                    10.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: MarqueeTextView(
                                  text: site.siteName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: isAlarmActive
                                        ? colors.error
                                        : colors.onSurface,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              8.horizontalSpace,
                              _buildStatusBadge(colors, summary),
                            ],
                          ),
                          2.verticalSpace,
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerHighest
                                      .commonOpacity(0.5),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  site.panelType.isNotEmpty
                                      ? site.panelType
                                      : 'Guard Panel',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10.5,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              6.horizontalSpace,
                              Text(
                                '•',
                                style: TextStyle(
                                  color: colors.outlineVariant,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              6.horizontalSpace,
                              Expanded(
                                child: Text(
                                  'ID: ${site.panelUserID}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11.5,
                                    color: colors.onSurfaceVariant
                                        .commonOpacity(0.8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    10.horizontalSpace,
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isAlarmActive
                            ? colors.error.commonOpacity(0.12)
                            : colors.surfaceContainerHighest.commonOpacity(0.6),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: isAlarmActive
                            ? colors.error
                            : colors.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              if (summary.latestAlert != null) ...[
                _buildLatestAlertBox(colors, summary.latestAlert!),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyBanner(ColorScheme colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: colors.error,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.white,
            size: 16,
          ),
          8.horizontalSpace,
          Expanded(
            child: Text(
              'EMERGENCY ALARM ACTIVE',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Text(
            '${widget.summary.activeAlertsCount} ALERT${widget.summary.activeAlertsCount > 1 ? 'S' : ''}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconBadge(ColorScheme colors, bool isAlarmActive) {
    final iconWidget = CustomImageLoadWidget(
      imageUrl: AppUtils.deviceLogo(widget.summary.site.panelType),
      height: 50,
      width: 50,
      fit: BoxFit.cover,
    );

    if (!isAlarmActive) return iconWidget;

    return ScaleTransition(scale: _pulseAnimation, child: iconWidget);
  }

  Widget _buildStatusBadge(ColorScheme colors, SiteAlarmSummary summary) {
    if (summary.hasActiveAlarm) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: colors.error,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '${summary.activeAlertsCount} ACTIVE',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 10,
            letterSpacing: 0.3,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.green.commonOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.commonOpacity(0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          5.horizontalSpace,
          Text(
            'ALL CLEAR',
            style: TextStyle(
              color: Colors.green.shade700,
              fontWeight: FontWeight.w800,
              fontSize: 8,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLatestAlertBox(ColorScheme colors, DigitalAlertModel alert) {
    final isUnAck = alert.isAcknowledged != 0;
    final boxBg = isUnAck
        ? colors.error.commonOpacity(0.08)
        : colors.surfaceContainerHighest.commonOpacity(0.35);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      margin: EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: boxBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isUnAck
              ? colors.error.commonOpacity(0.2)
              : colors.outlineVariant.commonOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isUnAck ? Icons.error_outline_rounded : Icons.history_rounded,
            size: 14,
            color: isUnAck ? colors.error : colors.onSurfaceVariant,
          ),
          6.horizontalSpace,
          Expanded(
            child: Text(
              '${alert.eventType.isNotEmpty ? alert.eventType : alert.alertType} • ${alert.message}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isUnAck ? FontWeight.w700 : FontWeight.w500,
                color: isUnAck ? colors.error : colors.onSurfaceVariant,
              ),
            ),
          ),
          4.horizontalSpace,
          Builder(
            builder: (context) {
              final formatted = AppUtils.formatDateTimeSeparate(
                alert.dateTime.toIso8601String(),
              );
              final displayTime =
                  '${formatted['date'] ?? ''} ${formatted['time'] ?? ''}'
                      .trim();

              return Text(
                displayTime,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurfaceVariant.commonOpacity(0.7),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
