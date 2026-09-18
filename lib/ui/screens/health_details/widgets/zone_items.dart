import 'package:di_cqur/db/db_model/settings_model/zone_master_model.dart';
import 'package:di_cqur/utils/app_exports.dart';

class ZoneItems extends StatelessWidget {
  final ColorScheme scheme;
  final int zoneNumber;
  final bool isLast;
  final bool isActive;
  final ZoneMasterModel? zoneModel;

  const ZoneItems({
    super.key,
    required this.scheme,
    required this.zoneNumber,
    required this.isLast,
    this.isActive = true,
    this.zoneModel,
  });

  @override
  Widget build(BuildContext context) {
    final wiredLabel = zoneModel?.zoneLabel ?? 'No Label';
    final rfLabel = zoneModel?.zoneRfLabel ?? 'No Label';

    final isWiredActive = zoneModel?.isActive ?? true;
    final isRfActive = zoneModel?.isRfActive ?? true;

    final bool zoneHealthy = isWiredActive && isRfActive;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: zoneHealthy
            ? scheme.surface
            : scheme.error.withValues(alpha: 0.025),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(isLast ? 20 : 0),
          top: Radius.circular(zoneNumber == 1 ? 20 : 0),
        ),
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.18),
                ),
              ),
      ),
      child: Row(
        children: [
          _buildZoneIcon(isHealthy: zoneHealthy),

          12.horizontalSpace,

          Expanded(
            child: _buildZoneInfo(
              context,
              wiredLabel: wiredLabel,
              rfLabel: rfLabel,
              isWiredActive: isWiredActive,
              isRfActive: isRfActive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoneIcon({required bool isHealthy}) {
    final color = isHealthy ? scheme.primary : scheme.error;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 56,
      width: 56,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.sensors_rounded, color: color, size: 23),

          Positioned(
            right: 7,
            top: 7,
            child: Container(
              height: 7,
              width: 7,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoneInfo(
    BuildContext context, {
    required String wiredLabel,
    required String rfLabel,
    required bool isWiredActive,
    required bool isRfActive,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final bool zoneHealthy = isWiredActive && isRfActive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                'Zone $zoneNumber',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.1,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (zoneModel?.zoneMessage != null &&
                zoneModel!.zoneMessage!.trim().isNotEmpty &&
                !zoneHealthy) ...[
              8.horizontalSpace,
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: scheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: scheme.error.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  zoneModel!.zoneMessage!,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: scheme.error,
                  ),
                ),
              ),
            ],
          ],
        ),

        4.verticalSpace,

        Row(
          children: [
            Expanded(
              child: _buildZoneType(
                label: 'Wired',
                value: wiredLabel,
                icon: Icons.cable_rounded,
                isActive: isWiredActive,
              ),
            ),

            7.horizontalSpace,

            Expanded(
              child: _buildZoneType(
                label: 'RF',
                value: rfLabel,
                icon: Icons.wifi_tethering_rounded,
                isActive: isRfActive,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildZoneType({
    required String label,
    required String value,
    required IconData icon,
    required bool isActive,
  }) {
    final statusColor = isActive ? Colors.green : scheme.error;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: statusColor.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Container(
            height: 25,
            width: 25,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 12, color: statusColor),
          ),

          7.horizontalSpace,

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),

                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),

          5.horizontalSpace,

          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: 7,
            width: 7,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: statusColor.withValues(alpha: 0.25),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
