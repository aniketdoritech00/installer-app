import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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
      crossAxisAlignment: CrossAxisAlignment.center, // center vertically
      children: [
        if (heading.isNotEmpty)
          Expanded(
            child: Text(
              heading,
              style: headingStyle ?? const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        if (heading.isNotEmpty) SizedBox(width: spacing),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start, // center vertically
            mainAxisAlignment: MainAxisAlignment.spaceBetween,    // start from left
            children: [
              Flexible(
                child: Text(
                  text,
                  style: textStyle ?? const TextStyle(color: Colors.black87),
                  overflow: TextOverflow.ellipsis, // handle long text
                ),
              ),
              if (icon != null) ...[
                SizedBox(width: 4),
                Icon(icon, size: 20),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}


// import 'package:flutter/material.dart';
//
// class LabeledTextField extends StatelessWidget {
//   final String label;
//   final String? hintText;
//   final TextEditingController controller;
//   final IconData prefixIcon;
//   final TextInputType? keyboardType;
//   final bool obscureText;
//   final String? Function(String?)? validator;
//   final int? maxLines;
//   final int? minLines;
//   final bool readOnly;
//   final VoidCallback? onTap;
//   final Widget? suffixIcon;
//   final TextInputAction? textInputAction;
//   final ValueChanged<String>? onChanged;
//   final EdgeInsets? contentPadding;
//   final double? labelWidth;
//   final double? iconSize;
//   final bool showBorder;
//   final String? initialValue;
//   final bool isRequired;
//   final Color? labelColor;
//   final Color? iconColor;
//   final TextAlign? labelTextAlign;
//
//    LabeledTextField({
//     super.key,
//     required this.label,
//     required this.controller,
//     required this.prefixIcon,
//     this.hintText,
//     this.keyboardType,
//     this.obscureText = false,
//     this.validator,
//     this.maxLines = 1,
//     this.minLines,
//     this.readOnly = false,
//     this.onTap,
//     this.suffixIcon,
//     this.textInputAction,
//     this.onChanged,
//     this.contentPadding,
//     this.labelWidth,
//     this.iconSize = 24,
//     this.showBorder = true,
//     this.initialValue,
//     this.isRequired = false,
//     this.labelColor,
//     this.iconColor,
//     this.labelTextAlign,
//   }){
//     if (initialValue != null) {
//       controller.text = initialValue!;
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;
//
//     return Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         // Bold Label
//         Container(
//           constraints: BoxConstraints(
//             minWidth: labelWidth ?? 120,
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 children: [
//                   Expanded(
//                     child: Text(
//                       label,
//                       textAlign: labelTextAlign,
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                         fontSize: 16,
//                         color: labelColor ?? Colors.black87,
//                       ),
//                     ),
//                   ),
//                   if (isRequired)
//                     Text(
//                       ' *',
//                       style: TextStyle(
//                         color: Colors.red,
//                         fontWeight: FontWeight.bold,
//                         fontSize: 16,
//                       ),
//                     ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(width: 16),
//         Expanded(
//           child: TextFormField(
//             controller: controller,
//             keyboardType: keyboardType,
//             obscureText: obscureText,
//             validator: validator,
//             maxLines: maxLines,
//             minLines: minLines,
//             readOnly: readOnly,
//             onTap: onTap,
//             textInputAction: textInputAction,
//             onChanged: onChanged,
//             style: TextStyle(
//               fontSize: 16,
//               color: Colors.black87,
//             ),
//             decoration: InputDecoration(
//               hintText: hintText,
//               hintStyle: TextStyle(
//                 color: Colors.grey[600],
//                 fontSize: 16,
//               ),
//               prefixIcon: Icon(
//                 prefixIcon,
//                 size: iconSize,
//                 color: iconColor ?? colorScheme.primary,
//               ),
//               suffixIcon: suffixIcon,
//               contentPadding: contentPadding ??
//                   const EdgeInsets.symmetric(
//                     vertical: 16,
//                     horizontal: 12,
//                   ),
//               border: showBorder
//                   ? OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: BorderSide(
//                   color: Colors.grey[400]!,
//                 ),
//               )
//                   : InputBorder.none,
//               enabledBorder: showBorder
//                   ? OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: BorderSide(
//                   color: Colors.grey[400]!,
//                 ),
//               )
//                   : InputBorder.none,
//               focusedBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: BorderSide(
//                   color: colorScheme.primary,
//                   width: 2,
//                 ),
//               ),
//               errorBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: BorderSide(
//                   color: Colors.red,
//                   width: 2,
//                 ),
//               ),
//               focusedErrorBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: BorderSide(
//                   color: Colors.red,
//                   width: 2,
//                 ),
//               ),
//               filled: !showBorder,
//               fillColor: !showBorder ? Colors.grey[100] : null,
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }