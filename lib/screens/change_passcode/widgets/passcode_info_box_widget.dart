import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeInfoBoxWidget extends StatelessWidget {
  const PasscodeInfoBoxWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: primary.commonOpacity(.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.commonOpacity(.10)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: primary.commonOpacity(.10),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.info_outline_rounded, size: 19, color: primary),
          ),
          10.horizontalSpace,
          Expanded(
            child: Text(
              'Enter your current PIN and choose a new 4-digit PIN.',
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
