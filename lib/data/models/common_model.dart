import 'package:di_cqur/core/utils/app_exports.dart';

class SystemStatusInfo extends Equatable {
  final String label;
  final Color color;
  final IconData icon;
  final String description;

  const SystemStatusInfo({
    required this.label,
    required this.color,
    required this.icon,
    required this.description,
  });

  @override
  List<Object?> get props => [label, color, icon, description];
}

class DeviceStatusInfo extends Equatable {
  final String label;
  final Color color;
  final String description;
  final IconData icon;

  const DeviceStatusInfo({
    required this.label,
    required this.color,
    required this.description,
    required this.icon,
  });

  @override
  List<Object?> get props => [label, color, description, icon];
}

class PanelTypeInfo extends Equatable {
  final String label;
  final String icon;

  const PanelTypeInfo({required this.label, required this.icon});

  @override
  List<Object?> get props => [label, icon];

  @override
  String toString() => label;
}
