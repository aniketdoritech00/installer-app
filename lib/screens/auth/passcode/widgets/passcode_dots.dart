import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeDots extends StatelessWidget {
  final List<String> enteredPasscode;
  final bool obscurePasscode;
  final bool isLocked;
  final VoidCallback onToggleObscure;

  const PasscodeDots({
    super.key,
    required this.enteredPasscode,
    required this.obscurePasscode,
    required this.isLocked,
    required this.onToggleObscure,
  });

  static const int _passcodeLength = 4;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: List.generate(_passcodeLength, (index) {
            final isFilled = index < enteredPasscode.length;
            return CommonContainer(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 24,
              height: 24,
              alignment: Alignment.center,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                width: isFilled ? 20 : 16,
                height: isFilled ? 20 : 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isFilled
                      ? colors.primary
                      : colors.surfaceContainerHighest.withValues(alpha: 0.6),
                  border: Border.all(
                    color: isFilled
                        ? colors.primary
                        : colors.outlineVariant.withValues(alpha: 0.5),
                    width: isFilled ? 2 : 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isFilled
                          ? colors.primary.withValues(alpha: 0.35)
                          : Colors.transparent,
                      blurRadius: isFilled ? 6 : 0,
                      spreadRadius: isFilled ? 1 : 0,
                      offset: isFilled ? const Offset(0, 2) : Offset.zero,
                    ),
                  ],
                ),
                child: !obscurePasscode && isFilled
                    ? Center(
                        child: Text(
                          index < enteredPasscode.length
                              ? enteredPasscode[index]
                              : '',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: colors.onPrimary,
                          ),
                        ),
                      )
                    : null,
              ),
            );
          }),
        ),
        18.verticalSpace,
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: isLocked ? null : onToggleObscure,
            child: CommonContainer(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: colors.primary.withValues(alpha: 0.08),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    obscurePasscode
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 16,
                    color: colors.primary,
                  ),
                  6.horizontalSpace,
                  Text(
                    obscurePasscode ? 'Show digits' : 'Hide digits',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.primary,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
