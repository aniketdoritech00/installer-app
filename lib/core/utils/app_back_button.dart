import 'package:di_cqur/core/utils/app_exports.dart';

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: colors.outlineVariant, width: 0.5),
      ),
      child: IconButton(
        onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
        padding: EdgeInsets.zero,
        icon: Icon(Icons.arrow_back_rounded, size: 21, color: colors.onSurface),
        tooltip: 'Back',
      ),
    );
  }
}
