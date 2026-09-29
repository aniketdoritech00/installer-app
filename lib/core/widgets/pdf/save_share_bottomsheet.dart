import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/pdf/save_pdf.dart';
import 'package:di_cqur/core/widgets/pdf/share_pdf.dart';

void showPdfOptionsSheet(
  BuildContext context,
  Uint8List bytes,
) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  CustomBottomSheet.show(
    context: context,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "PDF Options",
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        20.verticalSpace,
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: colors.primary.commonOpacity(0.15),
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
       12.verticalSpace,
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: colors.primary.commonOpacity(0.15),
              child: Icon(Icons.download, color: colors.primary),
            ),
            title: const Text("Save PDF"),
            subtitle: const Text("Save to Downloads folder"),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () async {
              await savePdf(bytes);
              context.showSuccess('PDF saved successfully');
              Navigator.pop(context);

            },
          ),
        ),
        12.verticalSpace,
      ],
    ),
  );
}
