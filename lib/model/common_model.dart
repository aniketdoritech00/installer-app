import 'package:di_cqur/utils/app_exports.dart';

class SystemStatusInfo {
  final String label;
  final Color color;
  final IconData icon;
  final String description;

  SystemStatusInfo({
    required this.label,
    required this.color,
    required this.icon,
    required this.description,
  });
}

class DeviceStatusInfo {
  final String label;
  final Color color;
  final String description;
  final IconData icon;

  DeviceStatusInfo({
    required this.label,
    required this.color,
    required this.description,
    required this.icon,
  });
}
