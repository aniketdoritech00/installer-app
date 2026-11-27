import 'package:di_cqur/core/utils/app_exports.dart';

class BuildEmptyCard extends StatelessWidget {
  final ColorScheme scheme;
  final IconData icon;
  final String title;
  final String subtitle;

  const BuildEmptyCard({
    super.key,
    required this.scheme,
    required this.icon,
    required this.subtitle,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return CommonContainer(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.42),
        ),
      ),
      child: Column(
        children: [
          CommonContainer(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.07),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 24,
              color: scheme.primary.withValues(alpha: 0.60),
            ),
          ),
          11.verticalSpace,
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          4.verticalSpace,
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.58),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
