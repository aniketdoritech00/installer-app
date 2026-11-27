import 'package:di_cqur/core/utils/app_exports.dart';

class HealthActionCard extends StatelessWidget {
  final ColorScheme scheme;
  final VoidCallback onRefresh;
  final bool isLoading;

  const HealthActionCard({
    super.key,
    required this.scheme,
    required this.onRefresh,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return CommonContainer(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          CommonContainer(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.sync_rounded, color: scheme.primary, size: 21),
          ),
          11.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Health Status',
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                2.verticalSpace,
                Text(
                  'Get the latest panel status',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.60),
                  ),
                ),
              ],
            ),
          ),
          8.horizontalSpace,
          CommandGlassButton(
            label: 'Get Health',
            icon: Icons.refresh_rounded,
            onPressed: onRefresh,
            loading: isLoading,
            size: GlassButtonSize.small,
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
        ],
      ),
    );
  }
}
