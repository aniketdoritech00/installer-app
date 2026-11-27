import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeInfoBoxWidget extends StatelessWidget {
  const PasscodeInfoBoxWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final primary = colors.primary;

    return CommonContainer(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: primary.commonOpacity(.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primary.commonOpacity(.18), width: 1),
      ),
      child: Row(
        children: [
          CommonContainer(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: primary.commonOpacity(.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.info_outline_rounded, size: 20, color: primary),
          ),
          12.horizontalSpace,
          Expanded(
            child: Text(
              'Enter your current PIN and choose a new 4-digit PIN.',
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
