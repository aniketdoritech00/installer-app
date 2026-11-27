import 'package:di_cqur/core/utils/app_exports.dart';

class DialSummaryBox extends StatelessWidget {
  final int dialCount;
  final int retryCount;

  const DialSummaryBox({
    super.key,
    required this.dialCount,
    required this.retryCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CommonContainer(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.primaryContainer.commonOpacity(0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.commonOpacity(0.2), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: colors.primary, size: 20),
          12.horizontalSpace,
          Expanded(
            child: Text(
              "The security panel will make $dialCount dial attempt${dialCount == 1 ? '' : 's'} to emergency contacts, with $retryCount retry attempt${retryCount == 1 ? '' : 's'} in case of unanswered calls.",
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: colors.onSurface,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
