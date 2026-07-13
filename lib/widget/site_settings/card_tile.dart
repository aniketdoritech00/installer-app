import 'package:flutter/material.dart';

Widget tile({
  required BuildContext context,
  required IconData icon,
  required String title,
  required String subtitle,
  bool? value,
  ValueChanged<bool>? onChanged,
  VoidCallback? onTap,
  bool isFirst = false,
  bool isLast = false,
}) {
  final colors = Theme.of(context).colorScheme;

  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.vertical(
      top: isFirst ? const Radius.circular(16) : Radius.zero,
      bottom: isLast ? const Radius.circular(16) : Radius.zero,
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface)),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant)),
              ],
            ),
          ),
          if (value != null)
            Switch.adaptive(value: value, onChanged: onChanged),
          if (value == null)
            Icon(Icons.chevron_right,
                color: colors.onSurfaceVariant),
        ],
      ),
    ),
  );
}