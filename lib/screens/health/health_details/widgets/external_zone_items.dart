import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/health/health_details/widgets/zone_items.dart';

class ExternalZoneItems extends StatelessWidget {
  final ColorScheme scheme;
  final int externalZoneNumber;
  final int? zoneNumber;
  final String zoneLabel;
  final String message;
  final bool isLast;

  const ExternalZoneItems({
    super.key,
    required this.scheme,
    required this.externalZoneNumber,
    required this.zoneNumber,
    required this.zoneLabel,
    required this.message,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final hasAlarm = message.trim().isNotEmpty;
    final resolvedStatus = ZoneStatusUI.resolve(
      override: message,
      defaultValue: 'Normal',
      defaultIcon: Icons.sensors_rounded,
    );
    final recognizedStatuses = const {
      'Alarm',
      'Fire',
      'Short',
      'Open',
      'Isolate',
    };
    final statusUI = hasAlarm && !recognizedStatuses.contains(resolvedStatus.title)
        ? const ZoneStatusUI(
            title: 'Alarm',
            color: Colors.redAccent,
            icon: Icons.warning_amber_rounded,
          )
        : resolvedStatus;
    final statusColor = statusUI.color;
    final isFireOrShortOrAlarm = const {
      'Alarm',
      'Fire',
      'Short',
    }.contains(statusUI.title);
    final overallColor = statusColor;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: hasAlarm ? statusColor.commonOpacity(0.04) : scheme.surface,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(isLast ? 20 : 0),
        ),
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: scheme.outlineVariant.commonOpacity(0.20),
                ),
              ),
      ),
      child: Row(
        children: [
          _buildZoneIcon(
            overallColor: overallColor,
            isFireOrShort: isFireOrShortOrAlarm,
          ),
          10.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Zone $externalZoneNumber',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.1,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (hasAlarm)
                      CommonContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.commonOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: statusColor.commonOpacity(0.30),
                          ),
                        ),
                        child: Text(
                          statusUI.title.toUpperCase(),
                          style: TextStyle(
                            fontSize: 6,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                            color: statusColor,
                          ),
                        ),
                      ),
                  ],
                ),
                4.verticalSpace,
                ZoneStatusTile(
                  scheme: scheme,
                  typeName: 'EXT',
                  labelName: zoneLabel,
                  statusUI: statusUI,
                  statusText: message.isNotEmpty ? message : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoneIcon({
    required Color overallColor,
    required bool isFireOrShort,
  }) {
    final icon = isFireOrShort
        ? Icons.local_fire_department_rounded
        : Icons.sensors_rounded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 54,
      width: 54,
      decoration: BoxDecoration(
        color: overallColor.commonOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: overallColor.commonOpacity(0.25), width: 1.2),
        boxShadow: isFireOrShort
            ? [
                BoxShadow(
                  color: overallColor.commonOpacity(0.20),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, color: overallColor, size: 24),
          Positioned(
            right: 6,
            top: 6,
            child: CommonContainer(
              height: 8,
              width: 8,
              decoration: BoxDecoration(
                color: overallColor,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: overallColor.commonOpacity(0.45),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
