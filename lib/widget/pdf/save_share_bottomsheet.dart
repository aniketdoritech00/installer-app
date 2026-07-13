import 'dart:typed_data';

import 'package:di_cqur/widget/pdf/save_pdf.dart';
import 'package:di_cqur/widget/pdf/share_pdf.dart';
import 'package:flutter/material.dart';

void showPdfOptionsSheet(
    BuildContext context,
    Uint8List bytes,
    ) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  showModalBottomSheet(
    context: context,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(20),
      ),
    ),
    builder: (_) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 5,
                width: 50,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              const SizedBox(height: 20),

              Text(
                "PDF Options",
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.primary.withOpacity(0.15),
                    child: Icon(Icons.share, color: colors.primary),
                  ),
                  title: const Text("Share PDF"),
                  subtitle: const Text("Share report via WhatsApp, Mail, etc."),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    Navigator.pop(context);
                    await sharePdf(bytes);
                  },
                ),
              ),

              const SizedBox(height: 12),

              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colors.primary.withOpacity(0.15),
                    child: Icon(Icons.download, color: colors.primary),
                  ),
                  title: const Text("Save PDF"),
                  subtitle: const Text("Save to Downloads folder"),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    Navigator.pop(context);
                    await savePdf(bytes);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("PDF saved successfully"),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      );
    },
  );
}