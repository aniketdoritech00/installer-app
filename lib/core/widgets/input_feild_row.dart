import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class InputFieldRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final bool readOnly;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final  String? Function(String?)? validator;

  const InputFieldRow({
    super.key,
    required this.label,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.readOnly = false,
    this.maxLines = 1,
    this.inputFormatters,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: TextFormField(
              validator: validator,
              controller: controller,
              keyboardType: keyboardType,
              readOnly: readOnly,
              maxLines: maxLines,

              inputFormatters:inputFormatters,
              decoration: InputDecoration(
                hintText: "Enter $label",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// import 'package:flutter/material.dart';
//
// Widget inputFieldRow({String? label ,TextEditingController? controller}) {
//   return Padding(
//     padding: const EdgeInsets.symmetric(vertical: 8),
//     child: Row(
//       children: [
//         SizedBox(
//           width: 100, // fixed label width
//           child: Text(
//             label?? '',
//             style: const TextStyle(fontWeight: FontWeight.bold),
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: TextField(
//             controller: controller,
//             decoration: InputDecoration(
//               hintText: "Enter $label",
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               isDense: true,
//             ),
//           ),
//         ),
//       ],
//     ),
//   );
// }
