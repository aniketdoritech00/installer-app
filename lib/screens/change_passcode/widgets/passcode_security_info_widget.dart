import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeSecurityInfoWidget extends StatelessWidget {
  const PasscodeSecurityInfoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = Colors.orange.shade700;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: dark ? Colors.orange.commonOpacity(.08) : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.commonOpacity(.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.security_rounded, color: color, size: 18),
          10.horizontalSpace,
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Text(
                'Avoid easy combinations such as 1234, 0000 or 1111.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
