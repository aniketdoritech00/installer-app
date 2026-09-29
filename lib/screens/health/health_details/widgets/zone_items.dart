import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';

class ZoneStatusUI {
  final String title;
  final Color color;
  final IconData icon;

  const ZoneStatusUI({
    required this.title,
    required this.color,
    required this.icon,
  });
}

class ZoneItems extends StatelessWidget {
  final ColorScheme scheme;
  final int zoneNumber;
  final bool isLast;
  final bool isActive;
  final ZoneMasterModel? zoneModel;
  final String? wiredStatusOverride;
  final String? rfStatusOverride;

  const ZoneItems({
    super.key,
    required this.scheme,
    required this.zoneNumber,
    required this.isLast,
    this.isActive = true,
    this.zoneModel,
    this.wiredStatusOverride,
    this.rfStatusOverride,
  });

  String _formatTitleCase(String text) {
    if (text.trim().isEmpty) return '';
    return text
        .trim()
        .split(' ')
        .map((word) {
          if (word.isEmpty) return '';
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  ZoneStatusUI _resolveZoneStatusUI(
    String? override,
    String defaultVal,
    bool isActive,
    String? zoneMessage,
    IconData defaultIcon,
  ) {
    final raw = (override != null && override.trim().isNotEmpty)
        ? override.trim()
        : defaultVal.trim();
    final upper = raw.toUpperCase();

    if (upper.contains('FIRE') || upper == 'F') {
      return const ZoneStatusUI(
        title: 'Fire',
        color: Colors.redAccent,
        icon: Icons.local_fire_department_rounded,
      );
    }

    if (upper.contains('SHORT') || upper == 'S') {
      return const ZoneStatusUI(
        title: 'Short',
        color: Colors.deepOrangeAccent,
        icon: Icons.flash_on_rounded,
      );
    }

    if (upper.contains('ISOLATE') || upper == 'I') {
      return ZoneStatusUI(
        title: 'Isolate',
        color: Colors.amber.shade900,
        icon: Icons.phonelink_erase_rounded,
      );
    }

    // Check if zone is in Alarm state (!isActive)
    if (!isActive) {
      final String msg = (zoneMessage != null && zoneMessage.trim().isNotEmpty)
          ? zoneMessage.trim()
          : 'Alarm';
      return ZoneStatusUI(
        title: msg,
        color: Colors.redAccent,
        icon: Icons.warning_amber_rounded,
      );
    }

    if (upper.contains('NORMAL') || upper == 'N' || isActive) {
      return ZoneStatusUI(
        title: 'Normal',
        color: Colors.green,
        icon: defaultIcon,
      );
    }

    return ZoneStatusUI(
      title: raw.isNotEmpty ? raw : 'Not Received',
      color: isActive ? Colors.green : Colors.redAccent,
      icon: defaultIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wiredNameLabel = zoneModel?.zoneLabel?.trim() ?? '';
    final rfNameLabel = zoneModel?.zoneRfLabel?.trim() ?? '';

    final isWiredActive = zoneModel?.isActive ?? true;
    final isRfActive = zoneModel?.isRfActive ?? true;

    final wiredUI = _resolveZoneStatusUI(
      wiredStatusOverride,
      'Normal',
      isWiredActive,
      zoneModel?.zoneMessage,
      Icons.cable_rounded,
    );

    final rfUI = _resolveZoneStatusUI(
      rfStatusOverride,
      'Normal',
      isRfActive,
      zoneModel?.zoneMessage,
      Icons.wifi_tethering_rounded,
    );

    final bool isFireOrShortOrAlarm =
        !isWiredActive ||
        !isRfActive ||
        wiredUI.title == 'Fire' ||
        wiredUI.title == 'Short' ||
        rfUI.title == 'Fire' ||
        rfUI.title == 'Short';

    final bool isIsolated =
        !isFireOrShortOrAlarm &&
        (wiredUI.title == 'Isolate' || rfUI.title == 'Isolate');

    final Color overallColor = isFireOrShortOrAlarm
        ? Colors.redAccent
        : (isIsolated ? Colors.amber.shade900 : Colors.green);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: overallColor == Colors.green
            ? scheme.surface
            : overallColor.commonOpacity(0.04),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(isLast ? 20 : 0),
          top: Radius.circular(zoneNumber == 1 ? 20 : 0),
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
          12.horizontalSpace,
          Expanded(
            child: _buildZoneInfo(
              context,
              wiredNameLabel: wiredNameLabel,
              rfNameLabel: rfNameLabel,
              wiredUI: wiredUI,
              rfUI: rfUI,
              overallColor: overallColor,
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
            child: Container(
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

  Widget _buildZoneInfo(
    BuildContext context, {
    required String wiredNameLabel,
    required String rfNameLabel,
    required ZoneStatusUI wiredUI,
    required ZoneStatusUI rfUI,
    required Color overallColor,
  }) {
    final textTheme = Theme.of(context).textTheme;

    final String customZoneName =
        (zoneModel?.zoneName != null &&
            zoneModel!.zoneName!.trim().isNotEmpty &&
            zoneModel!.zoneName!.trim().toLowerCase() != 'zone $zoneNumber')
        ? zoneModel!.zoneName!.trim()
        : '';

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
            if (overallColor != Colors.green) ...[
              8.horizontalSpace,
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: overallColor.commonOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: overallColor.commonOpacity(0.30)),
                ),
                child: Text(
                  wiredUI.title != 'Normal'
                      ? wiredUI.title.toUpperCase()
                      : rfUI.title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                    color: overallColor,
                  ),
                ),
              ),
            ],
          ],
        ),
        6.verticalSpace,
        Row(
          children: [
            Expanded(
              child: _buildZoneTypeTile(
                typeName: 'Wired',
                labelName: wiredNameLabel,
                ui: wiredUI,
              ),
            ),
            8.horizontalSpace,
            Expanded(
              child: _buildZoneTypeTile(
                typeName: 'RF',
                labelName: rfNameLabel,
                ui: rfUI,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildZoneTypeTile({
    required String typeName,
    required String labelName,
    required ZoneStatusUI ui,
  }) {
    final bool hasCustomLabel =
        labelName.isNotEmpty &&
        labelName.toLowerCase() != 'no label' &&
        labelName.toLowerCase() != typeName.toLowerCase();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ui.color.commonOpacity(0.28), width: 1.0),
      ),
      child: Row(
        children: [
          Container(
            height: 28,
            width: 28,
            decoration: BoxDecoration(
              color: ui.color.commonOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(ui.icon, size: 14, color: ui.color),
          ),
          8.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      typeName,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant.commonOpacity(0.70),
                      ),
                    ),
                    if (hasCustomLabel) ...[
                      4.horizontalSpace,
                      Text(
                        '•',
                        style: TextStyle(fontSize: 8, color: scheme.outline),
                      ),
                      4.horizontalSpace,
                      Expanded(
                        child: Text(
                          labelName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                2.verticalSpace,
                Text(
                  _formatTitleCase(ui.title),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: ui.color,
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
              color: ui.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: ui.color.commonOpacity(0.40),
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
