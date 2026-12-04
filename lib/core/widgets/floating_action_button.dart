import 'package:material_ui/material_ui.dart';

class AppFab extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;
  final IconData icon;
  final bool isMini;

  const AppFab({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon = Icons.add,
    this.isMini = false,
  });

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      isExtended: !isMini,
    );
  }
}
