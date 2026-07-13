import 'package:flutter/material.dart';

Future<void> showAppConfirmationDialog({
  required BuildContext context,
  String? title,
  String? message,
  String? cancelText,
  String? okText,
  VoidCallback? onCancel,
  VoidCallback? onOk,
}) {
  final theme = Theme.of(context);

  return showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),

        // 🔹 Title (centered)
        title: title != null
            ? Center(
          child: Text(
            title,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
        )
            : null,

        // 🔹 Message
        content: message != null
            ? Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        )
            : null,

        // 🔹 Buttons
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          if (cancelText != null)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                onCancel?.call();
              },
              child: Text(cancelText),
            ),

          if (okText != null)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                onOk?.call();
              },
              child: Text(okText),
            ),
        ],
      );
    },
  );
}