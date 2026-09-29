import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeMatchIndicatorWidget extends StatelessWidget {
  final bool isMatch;

  const PasscodeMatchIndicatorWidget({super.key, required this.isMatch});

  @override
  Widget build(BuildContext context) {
    final color = isMatch ? Colors.green : Colors.red;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: color.commonOpacity(.08),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.commonOpacity(.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isMatch ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 17,
            color: color,
          ),
          6.horizontalSpace,
          Text(
            isMatch ? 'Passcodes match' : 'Passcodes do not match',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
