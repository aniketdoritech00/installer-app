import 'package:di_cqur/core/utils/app_exports.dart';

class BiometricFooterBrandingWidget extends StatelessWidget {
  const BiometricFooterBrandingWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        CommonContainer(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: dark
                ? colorScheme.surfaceContainerHighest.commonOpacity(0.40)
                : colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colorScheme.outlineVariant.commonOpacity(0.35),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.commonOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CommonContainer(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: colorScheme.primary.commonOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.shield_rounded,
                  color: colorScheme.primary,
                  size: 18,
                ),
              ),
              10.horizontalSpace,
              Text(
                'Di-CQUR Security',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.primary,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        12.verticalSpace,
        Text(
          'Version ${AppConfig.version}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant.commonOpacity(0.60),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
