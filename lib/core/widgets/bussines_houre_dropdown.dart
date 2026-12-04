import 'package:material_ui/material_ui.dart';

Widget inputFieldRowDropdown({
  required String label,
  bool readOnly = false,
  required BuildContext context,
  TextEditingController? controller,
  List<String>? dropdownOptions,
  bool isTimePicker = false,
  void Function(TimeOfDay start, TimeOfDay end)? onTimeSelected,
  String? hintText,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8.0),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: dropdownOptions != null
              ? DropdownButtonFormField<String>(
                  initialValue: controller?.text.isNotEmpty == true
                      ? controller!.text
                      : null,
                  items: dropdownOptions
                      .map((tz) => DropdownMenuItem(value: tz, child: Text(tz)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null && controller != null) {
                      controller.text = val;
                    }
                  },
                  decoration:  InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)
                    ),
                    isDense: true,
                    hintText: hintText,
                  ),
                )
              : TextFormField(

                  controller: controller,
                  readOnly: isTimePicker,
                  decoration:  InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8) ),
                    isDense: true,
                    hintText: hintText, // use hint
                  ),

                  onTap: isTimePicker
                      ? () async {
                          final start = await showTimePicker(
                            context: context, // use widget context here
                            initialTime: TimeOfDay.now(),
                          );
                          if (start == null) return;

                          final end = await showTimePicker(
                            context: context, //use widget context here
                            initialTime: TimeOfDay(
                              hour: (start.hour + 1) % 24,
                              minute: start.minute,
                            ),
                          );
                          if (end == null) return;

                          controller?.text =
                              '${start.format(context)} - ${end.format(context)}';

                          if (onTimeSelected != null) {
                            onTimeSelected(start, end);
                          }
                        }
                      : null,
                ),
        ),
      ],
    ),
  );
}
