import 'package:di_cqur/core/utils/app_exports.dart';

Widget metric({
  required BuildContext context,
  required IconData icon,
  required String title,
  required String value,
  required Color color,
}) {
  final cs = Theme.of(context).colorScheme;

  final displayValue = value.trim().isEmpty ? "-" : value;

  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: cs.outlineVariant),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.commonOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),

        Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              Text(
                displayValue,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class MetricUI {
  final String value;
  final Color color;
  final IconData icon;

  MetricUI({required this.value, required this.color, required this.icon});
}

/// Battery status matric ui ---------------------------------
MetricUI getBatteryUI(String value) {
  final v = value.toLowerCase();

  if (v.contains("charging")) {
    return MetricUI(
      value: "Charging",
      color: Colors.green,
      icon: Icons.battery_charging_full,
    );
  } else if (v.contains("low")) {
    return MetricUI(value: "Low", color: Colors.red, icon: Icons.battery_alert);
  } else if (v.contains("not installed")) {
    return MetricUI(
      value: "Not Installed",
      color: Colors.grey,
      icon: Icons.battery_unknown,
    );
  }

  return MetricUI(value: "-", color: Colors.grey, icon: Icons.battery_std);
}

/// Network status matric ui ---------------------------------
MetricUI getSignalUI(String value) {
  final v = value.toLowerCase();

  if (v.contains("strong")) {
    return MetricUI(
      value: "Strong",
      color: Colors.green,
      icon: Icons.signal_cellular_4_bar,
    );
  } else if (v.contains("good")) {
    return MetricUI(
      value: "Good",
      color: Colors.lightGreen,
      icon: Icons.signal_cellular_alt,
    );
  } else if (v.contains("fair")) {
    return MetricUI(
      value: "Fair",
      color: Colors.orange,
      icon: Icons.network_cell,
    );
  } else if (v.contains("poor")) {
    return MetricUI(
      value: "Poor",
      color: Colors.red,
      icon: Icons.signal_cellular_off,
    );
  }

  return MetricUI(
    value: "-",
    color: Colors.grey,
    icon: Icons.signal_cellular_off,
  );
}

MetricUI getSystemUI(String value) {
  final v = value.toLowerCase();

  if (v.contains("armed:")) {
    return MetricUI(value: "Armed", color: Colors.red, icon: Icons.security);
  } else if (v.contains("disarm")) {
    return MetricUI(
      value: "Disarmed",
      color: Colors.green,
      icon: Icons.lock_open,
    );
  }

  return MetricUI(value: "-", color: Colors.grey, icon: Icons.help_outline);
}

String powerStatus(String value) {
  return value.trim().toLowerCase() == "yes" ? "Available" : "Not Connected";
}

MetricUI mainPower(String value) {
  final v = value.toLowerCase();

  if (v.contains("yes")) {
    return MetricUI(
      value: "Charging",
      color: Colors.green,
      icon: Icons.battery_charging_full,
    );
  } else if (v.contains("low")) {
    return MetricUI(value: "Low", color: Colors.red, icon: Icons.battery_alert);
  } else if (v.contains("not installed")) {
    return MetricUI(
      value: "Not Installed",
      color: Colors.grey,
      icon: Icons.battery_unknown,
    );
  }

  return MetricUI(value: "-", color: Colors.grey, icon: Icons.battery_std);
}
