import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/headings.dart';

Widget dropdownRow<T>({
  required String label,
  required List<T> options,
  required ValueChanged<T?> onChanged,
  T? value,
  String hint = 'Select',
  bool isCom = false,
  String Function(T item)? itemLabel,
  Widget Function(T item)? customItem,
  String? Function(T?)? validator,
  double labelWidth = 100,
  double verticalPadding = 8,
  double spacing = 12,
  double borderRadius = 8,
  double menuMaxHeight = 250,
  bool enabled = true,
}) {
  return Padding(
    padding: EdgeInsets.symmetric(vertical: verticalPadding),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (isCom)
          headingWidget(heading: label)
        else
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),

        SizedBox(width: spacing),

        Expanded(
          child: DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            menuMaxHeight: menuMaxHeight,
            onChanged: enabled ? onChanged : null,
            validator: validator,

            hint: Text(
              '$hint $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            items: options
                .map(
                  (item) => DropdownMenuItem<T>(
                    value: item,
                    child: customItem?.call(item) ??
                        Text(
                          itemLabel?.call(item) ?? item.toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  ),
                )
                .toList(),

            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
