import 'package:di_cqur/db/db_model/device_status_model.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/widget/health_status/matric_ui.dart';

class HealthOverviewWidget extends StatefulWidget {
  final ColorScheme scheme;
  final DeviceStatus device;

  const HealthOverviewWidget({
    super.key,
    required this.scheme,
    required this.device,
  });

  @override
  State<HealthOverviewWidget> createState() => _HealthOverviewWidgetState();
}

class _HealthOverviewWidgetState extends State<HealthOverviewWidget> {
  @override
  Widget build(BuildContext context) {
    final signal = getSignalUI(widget.device.signal);

    final battery = getBatteryUI(widget.device.battery);

    // Final statuses for Wired/RF
    final wiredSys = widget.device.wiredStatus.isNotEmpty
        ? widget.device.wiredStatus
        : widget.device.systemStatus;
    final rfSys = widget.device.rfStatus.isNotEmpty
        ? widget.device.rfStatus
        : widget.device.systemStatus;

    final metrics = <Widget>[
      _buildMetricCard(
        scheme: widget.scheme,
        icon: Icons.power_rounded,
        title: 'Main Power',
        value: powerStatus(widget.device.mainsPower),
        accent: Colors.orange,
      ),
      _buildMetricCard(
        scheme: widget.scheme,
        icon: Icons.solar_power_rounded,
        title: 'Solar Power',
        value: powerStatus(widget.device.solarPower),
        accent: Colors.amber,
      ),
      _buildMetricCard(
        scheme: widget.scheme,
        icon: Icons.security,
        title: 'Wired System',
        value: wiredSys.isEmpty ? "-" : wiredSys,
        accent:
            wiredSys.toUpperCase().contains("DISARMED") ||
                wiredSys.toUpperCase().contains("PANIC")
            ? Colors.red
            : Colors.green,
      ),
      _buildMetricCard(
        scheme: widget.scheme,
        icon: signal.icon,
        title: 'Signal',
        value: signal.value,
        accent: signal.color,
      ),
      _buildMetricCard(
        scheme: widget.scheme,
        icon: battery.icon,
        title: 'Battery',
        value: battery.value,
        accent: battery.color,
      ),
      if (widget.device.wiredAlarm.isNotEmpty)
        _buildMetricCard(
          scheme: widget.scheme,
          icon: Icons.notification_important_rounded,
          title: 'Wired Alarm',
          value: widget.device.wiredAlarm,
          accent: Colors.deepPurple,
        ),
      if (widget.device.rfAlarm.isNotEmpty)
        _buildMetricCard(
          scheme: widget.scheme,
          icon: Icons.add_alert_rounded,
          title: 'RF Alarm',
          value: widget.device.rfAlarm,
          accent: Colors.teal,
        ),
    ];

    // if (_zoneCount > 8)
    // {
    //   metrics.addAll([
    //
    //   ]);
    // }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 11,
        mainAxisSpacing: 11,
        childAspectRatio: 3.5,
      ),
      itemBuilder: (_, index) {
        return metrics[index];
      },
    );
  }

  Widget _buildMetricCard({
    required ColorScheme scheme,
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    final normalizedValue = value.trim();

    final unavailable =
        normalizedValue.isEmpty ||
        normalizedValue.toLowerCase() == 'not updated';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.48)),
        boxShadow: [
          BoxShadow(
            color: scheme.surface.commonOpacity(0.028),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accent, size: 10),
              ),
              10.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.62),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      unavailable ? 'Not Available' : normalizedValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        fontSize: 10,
                        color: unavailable
                            ? scheme.onSurfaceVariant.withValues(alpha: 0.50)
                            : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              10.horizontalSpace,
              if (!unavailable && normalizedValue != 'Not Installed')
                _buildLiveIndicator(scheme, unavailable, normalizedValue),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveIndicator(
    ColorScheme scheme,
    bool unavailable,
    String value,
  ) {
    final color = unavailable
        ? scheme.onSurfaceVariant.withValues(alpha: 0.40)
        : value.toUpperCase().contains('PANIC') ||
              value.toUpperCase().contains('DISARMED')
        ? Colors.red
        : Colors.green;

    return Container(
      padding: 4.all,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Container(
        height: 5,
        width: 5,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
