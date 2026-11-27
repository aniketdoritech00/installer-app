import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/zone_fault.dart';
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

  static ZoneStatusUI resolve({
    String? override,
    required String defaultValue,
    required IconData defaultIcon,
  }) {
    final raw = (override != null && override.trim().isNotEmpty)
        ? override.trim()
        : defaultValue.trim();
    final upper = raw.toUpperCase();

    if (upper.contains('FIRE') || upper == 'F') {
      return const ZoneStatusUI(
        title: 'Fire',
        color: Colors.redAccent,
        icon: Icons.local_fire_department_rounded,
      );
    }
    if (upper.contains('ALARM') || upper.contains('ALERT')) {
      return const ZoneStatusUI(
        title: 'Alarm',
        color: Colors.redAccent,
        icon: Icons.warning_amber_rounded,
      );
    }
    if (upper.contains('OPEN') && upper.contains('SHORT')) {
      return const ZoneStatusUI(
        title: 'Open + Short',
        color: Colors.deepOrangeAccent,
        icon: Icons.sensors_off_rounded,
      );
    }
    if (upper.contains('OPEN') || upper == 'O') {
      return const ZoneStatusUI(
        title: 'Open',
        color: Colors.deepOrangeAccent,
        icon: Icons.sensors_off_rounded,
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
    if (upper.contains('NORMAL') || upper == 'N') {
      return ZoneStatusUI(
        title: 'Normal',
        color: Colors.green,
        icon: defaultIcon,
      );
    }

    return ZoneStatusUI(
      title: raw.isNotEmpty ? raw : 'Unknown',
      color: Colors.blueGrey,
      icon: defaultIcon,
    );
  }
}

class ZoneItems extends StatelessWidget {
  final ColorScheme scheme;
  final int zoneNumber;
  final bool isLast;
  final bool isFirst;
  final ZoneMasterModel? zoneModel;
  final String? wiredStatusOverride;
  final String? rfStatusOverride;

  const ZoneItems({
    super.key,
    required this.scheme,
    required this.zoneNumber,
    required this.isLast,
    this.isFirst = false,
    this.zoneModel,
    this.wiredStatusOverride,
    this.rfStatusOverride,
  });

  @override
  Widget build(BuildContext context) {
    final wiredNameLabel = zoneModel?.zoneLabel?.trim() ?? 'Zone $zoneNumber';
    final rfNameLabel = zoneModel?.zoneRfLabel?.trim() ?? 'Zone $zoneNumber';

    final zoneFault = ZoneFault.typeFromStatusMessage(zoneModel?.zoneMessage);

    final wiredUI = ZoneStatusUI.resolve(
      override: zoneFault ?? wiredStatusOverride,
      defaultValue: 'Normal',
      defaultIcon: Icons.cable_rounded,
    );

    final rfUI = ZoneStatusUI.resolve(
      override: rfStatusOverride,
      defaultValue: 'Normal',
      defaultIcon: Icons.wifi_tethering_rounded,
    );

    final bool isFaultOrAlarm =
        wiredUI.title == 'Fire' ||
        wiredUI.title == 'Open' ||
        wiredUI.title == 'Open + Short' ||
        wiredUI.title == 'Short' ||
        wiredUI.title == 'Alarm' ||
        rfUI.title == 'Fire' ||
        rfUI.title == 'Open' ||
        rfUI.title == 'Open + Short' ||
        rfUI.title == 'Short' ||
        rfUI.title == 'Alarm';

    final bool isIsolated =
        !isFaultOrAlarm &&
        (wiredUI.title == 'Isolate' || rfUI.title == 'Isolate');

    final Color overallColor = isFaultOrAlarm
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
          top: Radius.circular(isFirst ? 20 : 0),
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
            isFireOrShort: isFaultOrAlarm,
          ),
          10.horizontalSpace,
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

  Widget _buildZoneInfo(
    BuildContext context, {
    required String wiredNameLabel,
    required String rfNameLabel,
    required ZoneStatusUI wiredUI,
    required ZoneStatusUI rfUI,
    required Color overallColor,
  }) {
    final textTheme = Theme.of(context).textTheme;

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
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.1,
                  color: scheme.onSurface,
                ),
              ),
            ),
            if (overallColor != Colors.green) ...[
              6.horizontalSpace,
              CommonContainer(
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
                    fontSize: 6,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                    color: overallColor,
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
              child: _buildZoneTypeTile(
                typeName: 'WI',
                labelName: wiredNameLabel,
                ui: wiredUI,
              ),
            ),
            5.horizontalSpace,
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
  }) => ZoneStatusTile(
    scheme: scheme,
    typeName: typeName,
    labelName: labelName,
    statusUI: ui,
  );
}

class ZoneStatusTile extends StatelessWidget {
  final ColorScheme scheme;
  final String typeName;
  final String labelName;
  final ZoneStatusUI statusUI;
  final String? statusText;

  const ZoneStatusTile({
    super.key,
    required this.scheme,
    required this.typeName,
    required this.labelName,
    required this.statusUI,
    this.statusText,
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

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.fromLTRB(5, 5, 10, 5),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: statusUI.color.commonOpacity(0.28),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          CommonContainer(
            height: 24,
            width: 24,
            decoration: BoxDecoration(
              color: statusUI.color.commonOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                typeName,
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: statusUI.color,
                ),
              ),
            ),
          ),
          8.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarqueeTextView(
                  labelName,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                MarqueeTextView(
                  statusText ?? _formatTitleCase(statusUI.title),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: statusUI.color,
                  ),
                ),
              ],
            ),
          ),
          5.horizontalSpace,
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: 3,
            width: 3,
            decoration: BoxDecoration(
              color: statusUI.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: statusUI.color.commonOpacity(0.40),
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
