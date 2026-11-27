import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeSecurityInfoWidget extends StatelessWidget {
  const PasscodeSecurityInfoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final warningColor = dark ? Colors.amber.shade400 : Colors.orange.shade800;

    return CommonContainer(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: warningColor.commonOpacity(dark ? .12 : .08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: warningColor.commonOpacity(dark ? .28 : .20),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CommonContainer(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: warningColor.commonOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.shield_outlined,
              color: warningColor,
              size: 20,
            ),
          ),
          12.horizontalSpace,
          Expanded(
            child: Text(
              'Avoid easy combinations such as 1234, 0000 or 1111.',
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.35,
                fontWeight: FontWeight.w500,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
