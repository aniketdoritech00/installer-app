import 'package:di_cqur/widget/headings.dart';
import 'package:flutter/material.dart';

Widget dropdownRow<T>({
  required String label,
   T? value,
  String? hint= "Select",
  required List<T> options,
  bool isCom = false,
  required ValueChanged<T?> onChanged,
  String? Function(T?)? validator,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        if (isCom) ...[
          headingWidget(heading: label),
        ] else ...[
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],

        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<T>(
            value: value,
            hint: Text("$hint $label"),
            isExpanded: true, // IMPORTANT
            menuMaxHeight: 250,
            items: options
                .map(
                  (item) => DropdownMenuItem<T>(
                    value: item,
                    child: Text(item.toString()),
                  ),
                )
                .toList(),
            onChanged: onChanged,
            validator: validator,
            decoration: InputDecoration(
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

// import 'package:dropdown_button2/dropdown_button2.dart';
// import 'package:flutter/material.dart';
//
// Expanded(
// child: DropdownButtonFormField2<T>(
// value: value,
// isExpanded: true,
// items: options.map(
// (item) => DropdownMenuItem<T>(
// value: item,
// child: Text(
// item.toString(),
// maxLines: 1,
// overflow: TextOverflow.ellipsis,
// ),
// ),
// ).toList(),
// onChanged: onChanged,
// decoration: InputDecoration(
// isDense: true,
// contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
// border: OutlineInputBorder(
// borderRadius: BorderRadius.circular(8),
// ),
// ),
// dropdownStyleData: DropdownStyleData(
// maxHeight: 250,
// decoration: BoxDecoration(
// borderRadius: BorderRadius.circular(8),
// ),
// ),
// menuItemStyleData: const MenuItemStyleData(
// height: 45,
// ),
// ),
// ),
