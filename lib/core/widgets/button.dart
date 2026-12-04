import 'package:material_ui/material_ui.dart';

Widget button({
  required String buttonName,
  VoidCallback? onPressed,
}) {
  return ElevatedButton(
    onPressed: onPressed,
    style: ElevatedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),
    child: Text(
      buttonName,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
