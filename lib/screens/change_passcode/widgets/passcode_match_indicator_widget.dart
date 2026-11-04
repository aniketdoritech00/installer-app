import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeMatchIndicatorWidget extends StatelessWidget {
  final bool isMatch;

  const PasscodeMatchIndicatorWidget({super.key, required this.isMatch});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = isMatch
        ? (dark ? Colors.green.shade400 : Colors.green.shade700)
        : (dark ? Colors.red.shade400 : Colors.red.shade700);

    return CommonContainer(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.commonOpacity(dark ? .14 : .08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.commonOpacity(dark ? .30 : .20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isMatch ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 18,
            color: color,
          ),
          8.horizontalSpace,
          Text(
            isMatch ? 'Passcodes match' : 'Passcodes do not match',
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
