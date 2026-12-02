import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/utils/zone_fault.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';

class ZoneFaultStatus extends StatelessWidget {
  final List<ZoneMasterModel> zones;
  final String? hooterStatus;
  final bool isHooterOn;

  const ZoneFaultStatus({
    super.key,
    required this.zones,
    this.hooterStatus,
    this.isHooterOn = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final faults = zones
        .expand(
          (zone) => ZoneFault.parseStatusMessages(
            zone.zoneIndex ?? 0,
            zone.zoneMessage,
            label: zone.zoneLabel ?? zone.zoneName,
          ),
        )
        .toList();
    final normalizedHooterStatus = hooterStatus?.trim().toUpperCase();
    final showHooterOpen =
        isHooterOn ||
        normalizedHooterStatus == 'OPEN' ||
        normalizedHooterStatus == 'ON';
    final faultsKey = faults
        .map((fault) => '${fault.zoneIndex}:${fault.type}')
        .join('|');

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: faults.isEmpty && !showHooterOpen
          ? const SizedBox.shrink(key: ValueKey('no-zone-faults'))
          : Padding(
              key: ValueKey('$faultsKey|hooter:$showHooterOpen'),
              padding: const EdgeInsets.only(top: 14),
              child: _FaultPanel(
                faults: faults,
                showHooterOpen: showHooterOpen,
                colors: colors,
              ),
            ),
    );
  }
}

class _FaultPanel extends StatelessWidget {
  final List<ZoneFault> faults;
  final bool showHooterOpen;
  final ColorScheme colors;

  const _FaultPanel({
    required this.faults,
    required this.showHooterOpen,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    const accent = Colors.deepOrange;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.10),
            colors.surface,
            colors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: accent,
                  size: 24,
                ),
              ),
              12.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Zone faults',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    2.verticalSpace,
                    Text(
                      'Check the affected panel zones',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              8.horizontalSpace,
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${faults.length + (showHooterOpen ? 1 : 0)} ACTIVE',
                  style: const TextStyle(
                    color: accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.35,
                  ),
                ),
              ),
            ],
          ),
          14.verticalSpace,
          if (showHooterOpen) _HooterOpenRow(colors: colors),
          ...faults.map((fault) => _FaultRow(fault: fault, colors: colors)),
        ],
      ),
    );
  }
}

class _HooterOpenRow extends StatelessWidget {
  final ColorScheme colors;

  const _HooterOpenRow({required this.colors});

  @override
  Widget build(BuildContext context) {
    const accent = Colors.deepOrange;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.volume_up_rounded, color: accent, size: 22),
          10.horizontalSpace,
          Expanded(
            child: Text(
              'Hooter Open',
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.18)),
            ),
            child: const Text(
              'OPEN',
              style: TextStyle(
                color: accent,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaultRow extends StatelessWidget {
  final ZoneFault fault;
  final ColorScheme colors;

  const _FaultRow({required this.fault, required this.colors});

  @override
  Widget build(BuildContext context) {
    const accent = Colors.deepOrange;
    final faultType = fault.type;
    final description = fault.description;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.sensors_off_rounded,
              color: accent,
              size: 18,
            ),
          ),
          10.horizontalSpace,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fault.label?.isNotEmpty == true
                      ? fault.label!
                      : 'Zone ${fault.zoneIndex}',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  2.verticalSpace,
                  Text(
                    description,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          8.horizontalSpace,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.18)),
            ),
            child: Text(
              faultType.toUpperCase(),
              style: const TextStyle(
                color: accent,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
