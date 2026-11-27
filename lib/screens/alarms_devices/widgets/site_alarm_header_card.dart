import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_load.dart';
import 'package:di_cqur/data/models/create_site_model.dart';

class SiteAlarmHeaderCard extends StatelessWidget {
  final SiteMasterModel? site;
  final int activeCount;
  final int totalCount;

  const SiteAlarmHeaderCard({
    super.key,
    required this.site,
    required this.activeCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasActive = activeCount > 0;

    return CommonContainer(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasActive
            ? colors.errorContainer.commonOpacity(0.2)
            : colors.primaryContainer.commonOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasActive
              ? colors.error.commonOpacity(0.4)
              : colors.primary.commonOpacity(0.2),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          CustomImageLoadWidget(
            imageUrl: AppUtils.isFireGuard(site?.panelType)
                ? AppAssets.fireNgLogo
                : AppAssets.guardNgLogo,
            height: 40,
          ),
          14.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeTextView(
                  site?.siteName ?? 'Site Name',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: colors.onSurface,
                  ),
                ),
                4.verticalSpace,
                Text(
                  'SIM: ${site?.simNumber ?? 'N/A'} • ${site?.panelType ?? 'Guard Panel'}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          10.horizontalSpace,
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              CommonContainer(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: hasActive ? colors.error : Colors.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  hasActive ? '$activeCount ACTIVE' : 'ALL CLEAR',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              6.verticalSpace,
              Text(
                'Total: $totalCount',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
