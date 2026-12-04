import 'dart:ui';

import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/matric_ui.dart';
import 'package:di_cqur/data/models/device_status_model.dart';

class HealthOverviewWidget extends StatefulWidget {
  final ColorScheme scheme;
  final DeviceStatus device;
  final bool? isFireGuard;

  const HealthOverviewWidget({
    super.key,
    required this.scheme,
    required this.device,
    this.isFireGuard,
  });

  @override
  State<HealthOverviewWidget> createState() => _HealthOverviewWidgetState();
}

class _HealthOverviewWidgetState extends State<HealthOverviewWidget> {
  bool get _hasHealthData {
    if (widget.device.phoneNo.isEmpty) return false;

    bool isValid(String? val) {
      if (val == null) return false;
      final clean = val.trim().toLowerCase();
      return clean.isNotEmpty &&
          clean != 'na' &&
          clean != 'not updated' &&
          clean != 'not available' &&
          clean != 'null' &&
          clean != '-';
    }

    return isValid(widget.device.mainsPower) ||
        isValid(widget.device.solarPower) ||
        isValid(widget.device.battery) ||
        isValid(widget.device.signal) ||
        isValid(widget.device.systemStatus) ||
        isValid(widget.device.silenceStatus) ||
        isValid(widget.device.hooterStatus) ||
        isValid(widget.device.fireSystem) ||
        isValid(widget.device.wiredZone) ||
        isValid(widget.device.rfZone) ||
        isValid(widget.device.wiredStatus) ||
        isValid(widget.device.rfStatus) ||
        isValid(widget.device.wiredAlarm) ||
        isValid(widget.device.rfAlarm);
  }

  bool _isFieldReceived(String? value) {
    if (value == null) return false;
    final clean = value.trim().toLowerCase();
    return clean.isNotEmpty &&
        clean != 'na' &&
        clean != 'not updated' &&
        clean != 'not available' &&
        clean != 'null' &&
        clean != '-';
  }

  String _formatTitleCase(String text) {
    if (text.trim().isEmpty) return '';
    return text
        .trim()
        .split(' ')
        .map((word) {
          if (word.isEmpty) return '';
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  MetricUIConfig _getMainPowerUI(String val) {
    final clean = val.trim().toUpperCase();
    if (clean == 'YES' || clean == 'NORMAL' || clean == 'OK') {
      return const MetricUIConfig(
        icon: Icons.power_rounded,
        color: Colors.green,
        label: 'Yes',
      );
    }
    if (clean == 'NO' || clean == 'FAIL' || clean == 'OFF') {
      return const MetricUIConfig(
        icon: Icons.power_off_rounded,
        color: Colors.redAccent,
        label: 'No',
      );
    }
    return MetricUIConfig(
      icon: Icons.power_rounded,
      color: Colors.green,
      label: val.isNotEmpty ? _formatTitleCase(val) : 'Not Received',
    );
  }

  MetricUIConfig _getSolarPowerUI(String val) {
    final clean = val.trim().toUpperCase();
    if (clean == 'YES' || clean == 'NORMAL' || clean == 'OK') {
      return const MetricUIConfig(
        icon: Icons.solar_power_rounded,
        color: Colors.green,
        label: 'Yes',
      );
    }
    if (clean == 'NO' || clean == 'OFF') {
      return const MetricUIConfig(
        icon: Icons.solar_power_outlined,
        color: Colors.redAccent,
        label: 'No',
      );
    }
    return MetricUIConfig(
      icon: Icons.solar_power_rounded,
      color: Colors.green,
      label: val.isNotEmpty ? _formatTitleCase(val) : 'Not Received',
    );
  }

  MetricUIConfig _getBatteryUIConfig(String val) {
    final clean = val.trim().toUpperCase();
    if (clean.contains('LOW') ||
        clean.contains('FAIL') ||
        clean.contains('NOT INSTALLED')) {
      return MetricUIConfig(
        icon: Icons.battery_alert_rounded,
        color: Colors.redAccent,
        label: clean.contains('NOT INSTALLED') ? 'Not Installed' : 'Low',
      );
    }
    return MetricUIConfig(
      icon: Icons.battery_full_rounded,
      color: Colors.green,
      label: val.isNotEmpty ? _formatTitleCase(val) : 'Ok',
    );
  }

  MetricUIConfig _getSignalUIConfig(String val) {
    final clean = val.trim().toUpperCase();
    if (clean.contains('POOR') || clean.contains('WEAK')) {
      return MetricUIConfig(
        icon: Icons.signal_cellular_alt_1_bar_rounded,
        color: Colors.orangeAccent,
        label: val.isNotEmpty ? _formatTitleCase(val) : 'Poor',
      );
    }
    if (clean.contains('NO') || clean.contains('FAIL')) {
      return MetricUIConfig(
        icon: Icons.signal_cellular_off_rounded,
        color: Colors.redAccent,
        label: val.isNotEmpty ? _formatTitleCase(val) : 'No Signal',
      );
    }
    return MetricUIConfig(
      icon: Icons.signal_cellular_4_bar_rounded,
      color: Colors.green,
      label: val.isNotEmpty ? _formatTitleCase(val) : 'Strong',
    );
  }

  MetricUIConfig _getSystemUI(String val) {
    if (widget.isFireGuard ?? AppSingleton.isFireGuard) {
      final cleanVal = val.trim().toUpperCase();
      final wiredVal = widget.device.wiredZone.trim().toUpperCase();
      final rfVal = widget.device.rfZone.trim().toUpperCase();

      final bool hasFire =
          cleanVal.contains('FIRE') ||
          cleanVal.contains('ALARM') ||
          wiredVal.contains('F') ||
          rfVal.contains('F');
      final bool hasShort =
          cleanVal.contains('SHORT') ||
          wiredVal.contains('S') ||
          rfVal.contains('S');
      final bool hasIsolate =
          cleanVal.contains('ISOLATE') ||
          wiredVal.contains('I') ||
          rfVal.contains('I');

      if (hasFire) {
        return const MetricUIConfig(
          icon: Icons.local_fire_department_rounded,
          color: Colors.redAccent,
          label: 'Fire',
        );
      }

      if (hasShort) {
        return const MetricUIConfig(
          icon: Icons.flash_on_rounded,
          color: Colors.redAccent,
          label: 'Short',
        );
      }

      if (hasIsolate) {
        return MetricUIConfig(
          icon: Icons.phonelink_erase_rounded,
          color: Colors.amber.shade900,
          label: 'Isolate',
        );
      }

      return const MetricUIConfig(
        icon: Icons.shield_rounded,
        color: Colors.green,
        label: 'Normal',
      );
    }

    final clean = val.trim().toUpperCase();
    if (clean.contains('ALARM') ||
        clean.contains('FIRE') ||
        clean.contains('PANIC') ||
        clean.contains('DISARMED')) {
      return MetricUIConfig(
        icon: Icons.gpp_bad_rounded,
        color: Colors.redAccent,
        label: val.isNotEmpty ? _formatTitleCase(val) : 'Alarm',
      );
    }
    return MetricUIConfig(
      icon: Icons.shield_rounded,
      color: Colors.green,
      label: val.isNotEmpty ? _formatTitleCase(val) : 'Normal',
    );
  }

  MetricUIConfig _getSilenceUI(String val) {
    final clean = val.trim().toUpperCase();
    if (clean == 'YES' || clean == 'ACTIVE' || clean == 'ON') {
      return MetricUIConfig(
        icon: Icons.volume_off_rounded,
        color: Colors.amber.shade900,
        label: 'Yes',
      );
    }
    return const MetricUIConfig(
      icon: Icons.volume_up_rounded,
      color: Colors.green,
      label: 'No',
    );
  }

  MetricUIConfig _getHooterUI(String val) {
    final clean = val.trim().toUpperCase();
    if (clean == 'OPEN' ||
        clean == 'ALARM' ||
        clean == 'ON' ||
        clean == 'FAIL') {
      return MetricUIConfig(
        icon: Icons.campaign_rounded,
        color: Colors.redAccent,
        label: val.isNotEmpty ? _formatTitleCase(val) : 'Open',
      );
    }
    return MetricUIConfig(
      icon: Icons.campaign_outlined,
      color: Colors.green,
      label: _formatTitleCase(val),
    );
  }

  MetricUIConfig _getZoneUI(String zoneVal, String defaultTitle) {
    final clean = zoneVal.trim().replaceAll(' ', '').toUpperCase();
    if (clean.isEmpty) {
      return const MetricUIConfig(
        icon: Icons.cable_rounded,
        color: Colors.grey,
        label: 'Not Received',
      );
    }

    bool hasFireOrShort = clean.contains('F') || clean.contains('S');
    bool hasIsolate = clean.contains('I');

    if (hasFireOrShort) {
      final List<String> parts = [];
      if (clean.contains('F')) parts.add('Fire');
      if (clean.contains('S')) parts.add('Short');
      return MetricUIConfig(
        icon: Icons.local_fire_department_rounded,
        color: Colors.redAccent,
        label: parts.join(', '),
      );
    }

    if (hasIsolate) {
      return MetricUIConfig(
        icon: Icons.phonelink_erase_rounded,
        color: Colors.amber.shade900,
        label: 'Isolate',
      );
    }

    return const MetricUIConfig(
      icon: Icons.check_circle_outline_rounded,
      color: Colors.green,
      label: 'Normal',
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasData = _hasHealthData;
    final bool isFireGuard = widget.isFireGuard ?? AppSingleton.isFireGuard;
    final metrics = <Widget>[];

    if (!isFireGuard) {
      // Standard Panel Metrics
      final systemState = AppUtils.cleanSystemStatusBody(
        widget.device.systemStatus,
      );
      final wiredSys = systemState == 'ARMED' || systemState == 'DISARMED'
          ? systemState
          : widget.device.wiredStatus.trim().isNotEmpty
          ? widget.device.wiredStatus
          : widget.device.systemStatus;
      final wiredSysDisplay = AppUtils.cleanSystemStatusBody(wiredSys);

      final mainsUI = _getMainPowerUI(widget.device.mainsPower);
      final solarUI = _getSolarPowerUI(widget.device.solarPower);
      final signalUI = _getSignalUIConfig(widget.device.signal);
      final batteryUI = _getBatteryUIConfig(widget.device.battery);

      metrics.addAll([
        _buildMetricCard(
          scheme: widget.scheme,
          icon: mainsUI.icon,
          title: 'Main Power',
          rawValue: widget.device.mainsPower,
          displayValue: powerStatus(widget.device.mainsPower),
          accent: mainsUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: solarUI.icon,
          title: 'Solar Power',
          rawValue: widget.device.solarPower,
          displayValue: powerStatus(widget.device.solarPower),
          accent: solarUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: Icons.security_rounded,
          title: 'Wired System',
          rawValue: wiredSysDisplay,
          displayValue: wiredSysDisplay.isEmpty
              ? "-"
              : _formatTitleCase(wiredSysDisplay),
          accent:
              wiredSysDisplay.toUpperCase().contains("DISARMED") ||
                  wiredSysDisplay.toUpperCase().contains("PANIC")
              ? Colors.redAccent
              : Colors.green,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: signalUI.icon,
          title: 'Signal',
          rawValue: widget.device.signal,
          displayValue: signalUI.label,
          accent: signalUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: batteryUI.icon,
          title: 'Battery',
          rawValue: widget.device.battery,
          displayValue: batteryUI.label,
          accent: batteryUI.color,
        ),
        if (widget.device.wiredAlarm.trim().isNotEmpty)
          _buildMetricCard(
            scheme: widget.scheme,
            icon: Icons.notification_important_rounded,
            title: 'Wired Alarm',
            rawValue: widget.device.wiredAlarm.trim(),
            displayValue: _formatTitleCase(widget.device.wiredAlarm.trim()),
            accent: Colors.redAccent,
          ),
        if (widget.device.rfAlarm.trim().isNotEmpty)
          _buildMetricCard(
            scheme: widget.scheme,
            icon: Icons.add_alert_rounded,
            title: 'RF Alarm',
            rawValue: widget.device.rfAlarm.trim(),
            displayValue: _formatTitleCase(widget.device.rfAlarm.trim()),
            accent: Colors.redAccent,
          ),
      ]);
    } else {
      // Fire Guard Dedicated Panel Metrics
      final wiredZoneVal = widget.device.wiredZone.isNotEmpty
          ? widget.device.wiredZone
          : widget.device.wiredStatus;

      final rfZoneVal = widget.device.rfZone.isNotEmpty
          ? widget.device.rfZone
          : widget.device.rfStatus;

      final String systemVal = widget.device.systemStatus.isNotEmpty
          ? widget.device.systemStatus
          : (widget.device.fireSystem.isNotEmpty
                ? widget.device.fireSystem
                : 'Normal');

      final mainsUI = _getMainPowerUI(widget.device.mainsPower);
      final solarUI = _getSolarPowerUI(widget.device.solarPower);
      final batteryUI = _getBatteryUIConfig(widget.device.battery);
      final signalUI = _getSignalUIConfig(widget.device.signal);
      final systemUI = _getSystemUI(systemVal);
      final silenceUI = _getSilenceUI(widget.device.silenceStatus);
      final hooterUI = _getHooterUI(widget.device.hooterStatus);
      final wiredZoneUI = _getZoneUI(wiredZoneVal, 'Wired Zone');
      final rfZoneUI = _getZoneUI(rfZoneVal, 'RF Zone');

      metrics.addAll([
        _buildMetricCard(
          scheme: widget.scheme,
          icon: mainsUI.icon,
          title: 'Main Power',
          rawValue: widget.device.mainsPower,
          displayValue: mainsUI.label,
          accent: mainsUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: solarUI.icon,
          title: 'Solar Power',
          rawValue: widget.device.solarPower,
          displayValue: solarUI.label,
          accent: solarUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: batteryUI.icon,
          title: 'Battery',
          rawValue: widget.device.battery,
          displayValue: batteryUI.label,
          accent: batteryUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: signalUI.icon,
          title: 'Signal',
          rawValue: widget.device.signal,
          displayValue: signalUI.label,
          accent: signalUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: systemUI.icon,
          title: 'System',
          rawValue: systemVal,
          displayValue: systemUI.label,
          accent: systemUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: silenceUI.icon,
          title: 'Silence',
          rawValue: widget.device.silenceStatus,
          displayValue: silenceUI.label,
          accent: silenceUI.color,
        ),
        if (_isFieldReceived(widget.device.hooterStatus))
          _buildMetricCard(
            scheme: widget.scheme,
            icon: hooterUI.icon,
            title: 'Hooter',
            rawValue: widget.device.hooterStatus,
            displayValue: hooterUI.label,
            accent: hooterUI.color,
          ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: wiredZoneUI.icon,
          title: 'Wired Zone',
          rawValue: wiredZoneVal,
          displayValue: wiredZoneUI.label,
          accent: wiredZoneUI.color,
        ),
        _buildMetricCard(
          scheme: widget.scheme,
          icon: rfZoneUI.icon,
          title: 'RF Zone',
          rawValue: rfZoneVal,
          displayValue: rfZoneUI.label,
          accent: rfZoneUI.color,
        ),
      ]);
    }

    final contentGrid = GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 11,
        mainAxisSpacing: 11,
        childAspectRatio: 3.7,
      ),
      itemBuilder: (_, index) {
        return metrics[index];
      },
    );

    if (!hasData) {
      return Stack(
        alignment: Alignment.center,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
            child: Opacity(opacity: 0.35, child: contentGrid),
          ),
          CommonContainer(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.scheme.surface.commonOpacity(0.88),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.amber.commonOpacity(0.40),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.commonOpacity(0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CommonContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.commonOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.pending_actions_rounded,
                        size: 13,
                        color: Colors.amber.shade800,
                      ),
                      5.horizontalSpace,
                      Text(
                        'HEALTH DATA PENDING',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
                10.verticalSpace,
                Text(
                  'Health Status Not Received Yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: widget.scheme.onSurface,
                  ),
                ),
                4.verticalSpace,
                Text(
                  'No panel health snapshot has been recorded for this device yet. Refresh status to fetch latest metrics.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: widget.scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return contentGrid;
  }

  Widget _buildMetricCard({
    required ColorScheme scheme,
    required IconData icon,
    required String title,
    required String rawValue,
    required String displayValue,
    required Color accent,
    VoidCallback? onTap,
  }) {
    final bool fieldReceived = _isFieldReceived(rawValue);
    final dark = Theme.of(context).brightness == Brightness.dark;

    final cardAccent = fieldReceived
        ? accent
        : scheme.onSurfaceVariant.commonOpacity(0.35);

    final String finalValue = fieldReceived
        ? _formatTitleCase(displayValue)
        : (rawValue.trim().toLowerCase() == 'not installed'
              ? 'Not Installed'
              : 'Not Received');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: fieldReceived
                ? (dark
                      ? cardAccent.commonOpacity(0.08)
                      : cardAccent.commonOpacity(0.04))
                : (dark
                      ? scheme.surfaceContainerHighest.commonOpacity(0.25)
                      : Colors.grey.shade100.commonOpacity(0.70)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: fieldReceived
                  ? cardAccent.commonOpacity(0.38)
                  : scheme.outlineVariant.commonOpacity(0.30),
              width: fieldReceived ? 1.2 : 1.0,
            ),
            boxShadow: fieldReceived
                ? [
                    BoxShadow(
                      color: cardAccent.commonOpacity(0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              CommonContainer(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: fieldReceived
                      ? cardAccent.commonOpacity(0.14)
                      : scheme.onSurfaceVariant.commonOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: fieldReceived
                      ? cardAccent
                      : scheme.onSurfaceVariant.commonOpacity(0.50),
                  size: 14,
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    MarqueeTextView(
                      title,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant.commonOpacity(0.80),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    MarqueeTextView(
                      finalValue,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: fieldReceived
                            ? FontWeight.w800
                            : FontWeight.w500,
                        fontSize: 10,
                        color: fieldReceived
                            ? (dark
                                  ? scheme.onSurface
                                  : cardAccent.commonOpacity(0.95))
                            : scheme.onSurfaceVariant.commonOpacity(0.60),
                      ),
                    ),
                  ],
                ),
              ),
              6.horizontalSpace,
              _buildFieldStatusDot(scheme, fieldReceived, cardAccent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldStatusDot(
    ColorScheme scheme,
    bool fieldReceived,
    Color accentColor,
  ) {
    if (!fieldReceived) {
      return CommonContainer(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: scheme.onSurfaceVariant.commonOpacity(0.40),
            width: 1.5,
          ),
        ),
      );
    }

    return CommonContainer(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: accentColor.commonOpacity(0.14),
        shape: BoxShape.circle,
      ),
      child: CommonContainer(
        height: 6,
        width: 6,
        decoration: BoxDecoration(
          color: accentColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: accentColor.commonOpacity(0.55), blurRadius: 5),
          ],
        ),
      ),
    );
  }
}

class MetricUIConfig {
  final IconData icon;
  final Color color;
  final String label;

  const MetricUIConfig({
    required this.icon,
    required this.color,
    required this.label,
  });
}
