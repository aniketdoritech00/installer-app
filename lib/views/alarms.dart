import 'package:avatar_glow/avatar_glow.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';
import '../cubits/alarm/alarm_cubit.dart';
import '../model/alarm_model.dart';
import '../repository/site_repo.dart';
import 'settings/widget/custom_button_map.dart';

class Alarms extends StatefulWidget {
  const Alarms({super.key});

  @override
  State<Alarms> createState() => _AlarmsState();
}

class _AlarmsState extends State<Alarms> {
  @override
  void initState() {
    super.initState();
    context.read<AlarmCubit>().loadAlerts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title:  Text(
          "Alarm Alerts",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
            letterSpacing: 0.5,),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        actions: [
          // IconButton.outlined(
          //   onPressed: () async {
          //     await context.read<AlarmCubit>().deleteAndResetAlert();
          //   },
          //   icon: const Icon(Icons.delete),
          // ),
        ],
      ),
      body: BlocBuilder<AlarmCubit, AlarmState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.message.isNotEmpty) {
            return Center(
              child: Text(
                state.message,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          if (state.alerts.isEmpty) {
            return SafeArea(
              top: false,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 64,
                      color: Colors.grey.commonOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "No Alerts Found",
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(
              left: 16,
              right: 16,
              top: 20,
              bottom: 150,
            ),
            itemCount: state.alerts.length,
            shrinkWrap: true,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final DigitalAlertModel alert = state.alerts[index];

              // Staggered Entrance Animation
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(
                  milliseconds: 400 + (index * 100).clamp(0, 600),
                ),
                curve: Curves.easeOutQuart,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 30 * (1 - value)),
                    child: Opacity(opacity: value, child: child),
                  );
                },
                child: AlertCard(
                  alert: alert,
                  state: state,
                  onTap: () async {
                    if (alert.isAcknowledged != 0 &&
                        !state.sendMessages.containsKey(alert.id)) {
                      context.read<ControlCubit>().reset(alert.phoneNumber);
                    }
                    if (alert.id != null && alert.isAcknowledged != 0) {
                      await context.read<AlarmCubit>().isCommandSend(
                        alert.id!,
                        alert.dateTime,
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class AlertCard extends StatelessWidget {
  final DigitalAlertModel alert;
  final AlarmState state;
  final VoidCallback onTap;

  const AlertCard({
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
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: statusColor.commonOpacity(0.3), width: 1.5),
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
                            text: "Operator: ${alert.operator}",
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.warning_amber_rounded,
                            color: Colors.orange,
                            text: "Event: ${alert.eventType}",
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            icon: Icons.message_outlined,
                            color: primaryColor,
                            text: alert.message,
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
