import 'package:flutter/material.dart';

import '../shared_preference/waiting_time_prefs.dart';
Future<void> showWaitingTimeDialog(BuildContext context) async {
  final prefs = WaitingTimePrefs();

  final savedValue = await prefs.getWaitingTime();
  String selectedValue = savedValue ?? "10";

  if (!context.mounted) return;

  final options = ["5", "10", "15", "30", "60", "120"];

  showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text("Set Waiting Time"),
            content: DropdownButtonFormField<String>(
              value: options.contains(selectedValue)
                  ? selectedValue
                  : options.first,
              decoration: const InputDecoration(
                labelText: "Select Time",
              ),
              items: options.map((value) {
                return DropdownMenuItem(
                  value: value,
                  child: Text("$value seconds"),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedValue = value;
                  });
                }
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              AppButton(
                text: "Save",
                height: 48,
                width: 100,
                borderRadius: 12,
                fontSize: 14,
                onPressed: () async {
                  await prefs.saveWaitingTime(selectedValue);

                  if (context.mounted) {
                    Navigator.pop(context);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          "Saved: $selectedValue seconds",
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          );
        },
      );
    },
  );
}
Future<void> showWaitingTimeDialogFreeText(BuildContext context) async {
  final controller = TextEditingController();
  final prefs = WaitingTimePrefs();

  final existingValue = await prefs.getWaitingTime();
  controller.text = existingValue ?? '';

  if (!context.mounted) return;

  showDialog(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);

      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Set Waiting Time'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Time in seconds',
            hintText: 'Enter seconds',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
          AppButton(
            text: 'Save',
            height: 48,
            width: 100,
            borderRadius: 12,
            fontSize: 14,
            onPressed: () async {
              final value = controller.text.trim();

              if (value.isEmpty) return;

              await prefs.saveWaitingTime(value);

              if (context.mounted) {
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Saved: $value sec'),
                  ),
                );
              }
            },
          ),
        ],
      );
    },
  );
}