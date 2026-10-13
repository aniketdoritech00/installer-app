import 'package:avatar_glow/avatar_glow.dart';
import 'package:di_cqur/data/models/alarm_model.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/devices/repositories/devices_repo.dart';
import 'package:di_cqur/screens/timing_and_protection/widgets/custom_button_map.dart';

class AlertsCardView extends StatelessWidget {
  final DigitalAlertModel alert;
  final AlarmState state;
  final VoidCallback onTap;

  const AlertsCardView({
    super.key,
    required this.alert,
    required this.state,
    required this.onTap,
  });

  String _formatDate(DateTime dt) {
    return "${dt.day.toString().padLeft(2, '0')}-"
        "${dt.month.toString().padLeft(2, '0')}-${dt.year} "
        "${dt.hour.toString().padLeft(2, '0')}:"
        "${dt.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final isActiveAlert = alert.isAcknowledged == 1;

    // Dynamic Colors based on alert status
    final statusColor = isActiveAlert ? Colors.redAccent : Colors.teal;
    final backgroundColor = theme.colorScheme.surface;

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: statusColor.commonOpacity(0.08),
            blurRadius: 5,
            spreadRadius: 2,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: statusColor.commonOpacity(0.3), width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          splashColor: statusColor.commonOpacity(0.1),
          highlightColor: statusColor.commonOpacity(0.05),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "ALERT", // Or alert.alertType if available
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              letterSpacing: 1.5,
                              color: statusColor,
                            ),
                          ),
                          FutureBuilder<String?>(
                            future: SiteRepository.getDeviceNameByPhone(
                              alert.phoneNumber,
                            ),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Text(
                                  "Resolving Site...",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.grey,
                                  ),
                                );
                              }
                              final deviceName = snapshot.data;
                              return Text(
                                deviceName ?? alert.phoneNumber,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          margin: EdgeInsets.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.dividerColor.commonOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _formatDate(alert.dateTime),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ),
                        4.verticalSpace,

                        // Status Message (if any)
                        if (state.sendMessages.containsKey(alert.id) ||
                            alert.isRequestReset.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(
                              state.sendMessages[alert.id] ??
                                  alert.isRequestReset,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: primaryColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                    15.horizontalSpace,
                    CustomButtonMap(
                      destinationLat: alert.siteData?.latitude ?? 0,
                      destinationLng: alert.siteData?.longitude ?? 0,
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(height: 1, thickness: 1),
                const SizedBox(height: 12),

                // Details Block
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(
                            icon: Icons.person_outline,
                            color: primaryColor,
                            text:
                                "Operator: ${alert.operator.isNotEmpty ? alert.operator : 'Security Zone'}",
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.warning_amber_rounded,
                            color: Colors.orange,
                            text:
                                "Event: ${alert.eventType.isNotEmpty ? alert.eventType : 'ALARM'}",
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.message_outlined,
                            color: primaryColor,
                            text: alert.message.isNotEmpty
                                ? alert.message
                                : 'Alarm Alert Triggered',
                            isExpanded: true,
                          ),
                        ],
                      ),
                    ),

                    /// LEADING ANIMATION ICON
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: AvatarGlow(
                        startDelay: const Duration(milliseconds: 0),
                        glowColor: statusColor,
                        glowShape: BoxShape.circle,
                        animate: isActiveAlert,
                        duration: const Duration(milliseconds: 2000),
                        curve: Curves.fastOutSlowIn,
                        child: Material(
                          elevation: isActiveAlert ? 8 : 2,
                          shape: const CircleBorder(),
                          color: statusColor,
                          child: const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: Icon(
                              Icons.notifications_active_rounded,
                              size: 28,
                              color: Colors.white,
                            ),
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

/// Helper widget for the detail rows
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final bool isExpanded;

  const _InfoRow({
    required this.icon,
    required this.color,
    required this.text,
    this.isExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        if (isExpanded)
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
                height: 1.3,
              ),
            ),
          )
        else
          Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          ),
      ],
    );
  }
}
