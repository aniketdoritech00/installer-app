import 'package:di_cqur/core/utils/app_exports.dart';

class HealthSectionHeader extends StatelessWidget {
  final ColorScheme scheme;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final Widget? subTrailing;

  const HealthSectionHeader({
    super.key,
    required this.scheme,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.subTrailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.60),
                ),
              ),
            ],
          ),
        ),
        ?trailing,
        if (subTrailing != null) ...[10.horizontalSpace, subTrailing!],
      ],
    );
  }
}
