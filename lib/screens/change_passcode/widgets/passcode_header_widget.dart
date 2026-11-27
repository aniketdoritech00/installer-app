import 'package:di_cqur/core/utils/app_exports.dart';

class PasscodeHeaderWidget extends StatelessWidget {
  final String siteName;

  const PasscodeHeaderWidget({super.key, required this.siteName});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final primary = colors.primary;

    return Column(
      children: [
        CommonContainer(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, primary.commonOpacity(.75)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: primary.commonOpacity(.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.lock_reset_rounded,
            color: Colors.white,
            size: 36,
          ),
        ),
        16.verticalSpace,
        Text(
          'Change Passcode',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: colors.onSurface,
          ),
        ),
        6.verticalSpace,
        Text(
          'Update the security PIN for $siteName',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}
