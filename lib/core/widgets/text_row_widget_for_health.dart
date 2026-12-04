import 'package:material_ui/material_ui.dart';

Widget labeledTextField({
  String heading = '',
  String text = '',
  IconData? icon,
  TextStyle? headingStyle,
  TextStyle? textStyle,
  double spacing = 8.0,
}) {
  return Padding(
    padding: const EdgeInsets.all(8.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (heading.isNotEmpty)
          Expanded(
            child: Text(
              heading,
              style:
                  headingStyle ?? const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        if (heading.isNotEmpty) SizedBox(width: spacing),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  text,
                  style: textStyle ?? const TextStyle(color: Colors.black87),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (icon != null) ...[SizedBox(width: 4), Icon(icon, size: 20)],
            ],
          ),
        ),
      ],
    ),
  );
}
