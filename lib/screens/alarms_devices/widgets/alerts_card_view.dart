import 'package:avatar_glow/avatar_glow.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/timing_and_protection/widgets/custom_button_map.dart';

class AlertsCardView extends StatefulWidget {
  final DigitalAlertModel alert;
  final AlarmState state;
  final VoidCallback onTap;

  const AlertsCardView({
    super.key,
    required this.alert,
    required this.state,
    required this.onTap,
  });

  @override
  State<AlertsCardView> createState() => _AlertsCardViewState();
}

class _AlertsCardViewState extends State<AlertsCardView> {
  late final Future<String?> _deviceNameFuture;

  @override
  void initState() {
    super.initState();
    _deviceNameFuture = SiteRepository.getDeviceNameByPhone(
      widget.alert.phoneNumber,
    );
  }

  String _formatDate(DateTime dt) {
    return "${dt.day.toString().padLeft(2, '0')}-"
        "${dt.month.toString().padLeft(2, '0')}-${dt.year} "
        "${dt.hour.toString().padLeft(2, '0')}:"
        "${dt.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final alert = widget.alert;
    final isActiveAlert = alert.isAcknowledged == 1;

    final statusColor = isActiveAlert ? colorScheme.error : colorScheme.primary;
    final statusMessage =
        widget.state.sendMessages[alert.id] ?? alert.isRequestReset;

    debugPrint(
      "Codinates ==> ${alert.siteData?.latitude}${alert.siteData?.longitude},",
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.commonOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withAlpha(isActiveAlert ? 100 : 40),
          width: isActiveAlert ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: statusColor.withAlpha(isActiveAlert ? 25 : 10),
            blurRadius: isActiveAlert ? 12 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          splashColor: statusColor.withAlpha(20),
          highlightColor: statusColor.withAlpha(10),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 4,
                      height: 16,
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    10.horizontalSpace,
                    Expanded(
                      child: Text(
                        "ALERT",
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 1.5,
                          color: statusColor,
                        ),
                      ),
                    ),
                    8.horizontalSpace,
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _formatDate(alert.dateTime),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (AppUtils.isValidCoordinates(
                          alert.siteData?.latitude,
                          alert.siteData?.longitude,
                        )) ...[
                          8.horizontalSpace,
                          CustomButtonMap(
                            destinationLat: alert.siteData?.latitude ?? 0,
                            destinationLng: alert.siteData?.longitude ?? 0,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),

                if (statusMessage.isNotEmpty) ...[
                  10.verticalSpace,
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      statusMessage,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: colorScheme.outlineVariant.withAlpha(60),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(
                            icon: Icons.person_outline_rounded,
                            iconColor: colorScheme.primary,
                            text:
                                "Operator: ${alert.operator.isNotEmpty ? alert.operator : 'Security Zone'}",
                          ),
                          6.verticalSpace,
                          _InfoRow(
                            icon: Icons.warning_amber_rounded,
                            iconColor: Colors.amber.shade700,
                            text:
                                "Event: ${alert.eventType.isNotEmpty ? alert.eventType : 'ALARM'}",
                          ),
                          6.verticalSpace,
                          _InfoRow(
                            icon: Icons.chat_bubble_outline_rounded,
                            iconColor: colorScheme.secondary,
                            text: alert.message.isNotEmpty
                                ? alert.message
                                : 'Alarm Alert Triggered',
                            isExpanded: true,
                          ),
                        ],
                      ),
                    ),
                    12.horizontalSpace,
                    AvatarGlow(
                      startDelay: const Duration(milliseconds: 0),
                      glowColor: statusColor,
                      glowShape: BoxShape.circle,
                      animate: isActiveAlert,
                      duration: const Duration(milliseconds: 2000),
                      curve: Curves.fastOutSlowIn,
                      child: Material(
                        elevation: isActiveAlert ? 4 : 0,
                        shape: const CircleBorder(),
                        color: statusColor,
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Icon(
                            isActiveAlert
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_none_rounded,
                            size: 24,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;
  final bool isExpanded;

  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.isExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: iconColor.commonOpacity(0.08),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: iconColor, size: 14),
        ),
        8.horizontalSpace,
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
            decoration: BoxDecoration(
              color: colorScheme.outlineVariant.commonOpacity(0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: colorScheme.onSurface,
              ),
              maxLines: isExpanded ? 2 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );

    return content;
  }
}
