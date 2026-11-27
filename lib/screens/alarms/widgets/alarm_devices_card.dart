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
  static const double _radius = 16;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  bool _pressed = false;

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
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final summary = widget.summary;
    final site = summary.site;
    final isAlarmActive = summary.hasActiveAlarm;
    final accentColor = isAlarmActive ? scheme.error : Colors.green;
    final cardBg = isAlarmActive
        ? Color.alphaBlend(
            scheme.errorContainer.commonOpacity(0.35),
            scheme.surfaceContainerLow,
          )
        : scheme.surfaceContainerLow;
    final borderColor = isAlarmActive
        ? scheme.error.commonOpacity(0.6)
        : scheme.outlineVariant.commonOpacity(0.5);
    final panelType = site.panelType.isNotEmpty
        ? site.panelType
        : 'Guard Panel';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Semantics(
        button: true,
        label:
            '${site.siteName}, $panelType, ID ${site.panelUserID}, '
            '${isAlarmActive ? '${summary.activeAlertsCount} active alerts' : 'all clear'}',
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_radius),
              boxShadow: [
                BoxShadow(
                  color: isAlarmActive
                      ? scheme.error.commonOpacity(0.18)
                      : accentColor.commonOpacity(0.08),
                  blurRadius: isAlarmActive ? 16 : 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: cardBg,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_radius),
                side: BorderSide(
                  color: borderColor,
                  width: isAlarmActive ? 1.6 : 1,
                ),
              ),
              child: InkWell(
                splashColor: accentColor.commonOpacity(0.08),
                highlightColor: accentColor.commonOpacity(0.04),
                onHighlightChanged: (v) {
                  if (_pressed != v) setState(() => _pressed = v);
                },
                onTap: () {
                  HapticFeedback.mediumImpact();
                  widget.onTap();
                },
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 5,
                        color: accentColor,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isAlarmActive) _buildEmergencyBanner(),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 15, 15, 15),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  _buildDeviceAvatar(isAlarmActive),
                                  12.horizontalSpace,
                                  Expanded(
                                    child: _buildInfo(
                                      scheme,
                                      textTheme,
                                      site.siteName,
                                      panelType,
                                      site.panelUserID.toString(),
                                      summary,
                                    ),
                                  ),
                                  8.horizontalSpace,
                                  _buildChevron(scheme, isAlarmActive),
                                ],
                              ),
                            ),
                            if (summary.latestAlert != null)
                              _buildLatestAlertBox(
                                scheme,
                                summary.latestAlert!,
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
        ),
      ),
    );
  }

  Widget _buildEmergencyBanner() {
    final count = widget.summary.activeAlertsCount;
    final scheme = Theme.of(context).colorScheme;

    return CommonContainer(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      color: scheme.error,
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: scheme.onError, size: 16),
          8.horizontalSpace,
          Expanded(
            child: Text(
              'EMERGENCY ALARM ACTIVE',
              style: TextStyle(
                color: scheme.onError,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Text(
            '$count ALERT${count > 1 ? 'S' : ''}',
            style: TextStyle(
              color: scheme.onError,
              fontWeight: FontWeight.w800,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceAvatar(bool isAlarmActive) {
    final logo = CustomImageLoadWidget(
      imageUrl: AppUtils.deviceLogo(widget.summary.site.panelType),
      height: 50,
    );

    if (!isAlarmActive) return logo;
    return ScaleTransition(scale: _pulseAnimation, child: logo);
  }

  Widget _buildInfo(
    ColorScheme scheme,
    TextTheme textTheme,
    String siteName,
    String panelType,
    String userId,
    SiteAlarmSummary summary,
  ) {
    final isAlarmActive = summary.hasActiveAlarm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: MarqueeTextView(
                siteName,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isAlarmActive ? scheme.error : scheme.onSurface,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            10.horizontalSpace,
            _buildStatusBadge(scheme, textTheme, summary),
          ],
        ),
        6.verticalSpace,
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildInfoChip(
              scheme,
              textTheme,
              icon: Icons.memory_rounded,
              text: panelType,
            ),
            _buildInfoChip(
              scheme,
              textTheme,
              icon: Icons.tag_rounded,
              text: userId,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoChip(
    ColorScheme scheme,
    TextTheme textTheme, {
    required IconData icon,
    required String text,
  }) {
    return CommonContainer(
      constraints: const BoxConstraints(maxWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.commonOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: scheme.onSurfaceVariant),
          2.horizontalSpace,
          Flexible(
            child: MarqueeTextView(
              text,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(
    ColorScheme scheme,
    TextTheme textTheme,
    SiteAlarmSummary summary,
  ) {
    final isAlarmActive = summary.hasActiveAlarm;
    final color = isAlarmActive ? scheme.error : Colors.green;
    final label = isAlarmActive
        ? '${summary.activeAlertsCount} ACTIVE'
        : 'ALL CLEAR';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.commonOpacity(isAlarmActive ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CommonContainer(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.commonOpacity(0.5),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          6.horizontalSpace,
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 8,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChevron(ColorScheme scheme, bool isAlarmActive) {
    return CommonContainer(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isAlarmActive
            ? scheme.error.commonOpacity(0.12)
            : scheme.surfaceContainerHighest.commonOpacity(0.6),
      ),
      child: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: isAlarmActive ? scheme.error : scheme.onSurfaceVariant,
      ),
    );
  }

  Widget _buildLatestAlertBox(ColorScheme scheme, DigitalAlertModel alert) {
    final isUnAck = alert.isAcknowledged != 0;

    final formatted = AppUtils.formatDateTimeSeparate(
      alert.dateTime.toIso8601String(),
    );
    final displayTime = '${formatted['date'] ?? ''} ${formatted['time'] ?? ''}'
        .trim();
    final title = alert.eventType.isNotEmpty
        ? alert.eventType
        : alert.alertType;

    return CommonContainer(
      margin: const EdgeInsets.fromLTRB(8, 0, 12, 14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isUnAck
            ? scheme.error.commonOpacity(0.08)
            : scheme.surfaceContainerHighest.commonOpacity(0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUnAck
              ? scheme.error.commonOpacity(0.2)
              : scheme.outlineVariant.commonOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isUnAck ? Icons.error_outline_rounded : Icons.history_rounded,
            size: 14,
            color: isUnAck ? scheme.error : scheme.onSurfaceVariant,
          ),
          6.horizontalSpace,
          Expanded(
            child: Text(
              '$title • ${alert.message}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isUnAck ? FontWeight.w700 : FontWeight.w500,
                color: isUnAck ? scheme.error : scheme.onSurfaceVariant,
              ),
            ),
          ),
          6.horizontalSpace,
          Text(
            displayTime,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: scheme.onSurfaceVariant.commonOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}
