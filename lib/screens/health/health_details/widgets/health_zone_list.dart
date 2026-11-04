import 'package:flutter/material.dart';
import 'package:di_cqur/core/widgets/common_container.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:di_cqur/core/constants/app_singleton.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/screens/health/health_details/widgets/zone_items.dart';
import 'package:di_cqur/screens/health/widgets/build_empty_card.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';

class HealthZoneList extends StatelessWidget {
  final ColorScheme scheme;
  final DeviceStatus device;
  final List<ZoneMasterModel>? initialZones;

  const HealthZoneList({
    super.key,
    required this.scheme,
    required this.device,
    this.initialZones,
  });

  static String resolveZoneCharStatus(String codeString, int index) {
    final clean = codeString.trim().replaceAll(' ', '').toUpperCase();
    if (index >= 0 && index < clean.length) {
      final char = clean[index];
      if (char == 'F') return 'Fire';
      if (char == 'S') return 'Short';
      if (char == 'I') return 'Isolate';
      if (char == 'N') return 'Normal';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ZoneCubit, ZoneState>(
      builder: (context, state) {
        final List<ZoneMasterModel>? zones = (state is ZoneLoaded)
            ? state.zones
            : initialZones;

        if (zones != null) {
          if (zones.isEmpty) {
            return BuildEmptyCard(
              scheme: scheme,
              icon: Icons.grid_off_rounded,
              title: 'No zones available',
              subtitle:
                  'Click "Sync All Zones" to fetch zone information from the panel.',
            );
          }

          return CommonContainer(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
              boxShadow: [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.025),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: List.generate(zones.length, (index) {
                final zoneModel = zones[index];
                final zoneNumber = zoneModel.zoneIndex ?? (index + 1);
                String? wiredOverride;
                String? rfOverride;
                if (AppSingleton.isFireGuard) {
                  wiredOverride = resolveZoneCharStatus(
                    device.wiredZone.isNotEmpty
                        ? device.wiredZone
                        : device.wiredStatus,
                    index,
                  );
                  rfOverride = resolveZoneCharStatus(
                    device.rfZone.isNotEmpty ? device.rfZone : device.rfStatus,
                    index,
                  );
                }
                return ZoneItems(
                  key: ValueKey('zone_${zoneModel.id ?? index}_$zoneNumber'),
                  scheme: scheme,
                  zoneNumber: zoneNumber,
                  isLast: index == zones.length - 1,
                  isActive: zoneModel.isActive ?? true,
                  zoneModel: zoneModel,
                  wiredStatusOverride: wiredOverride,
                  rfStatusOverride: rfOverride,
                );
              }),
            ),
          );
        }

        if (state is ZoneLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state is ZoneError) {
          return BuildEmptyCard(
            scheme: scheme,
            icon: Icons.error_outline_rounded,
            title: 'Error loading zones',
            subtitle: state.message,
          );
        }

        return BuildEmptyCard(
          scheme: scheme,
          icon: Icons.sync_rounded,
          title: 'Sync Required',
          subtitle: 'Please sync to see zone details.',
        );
      },
    );
  }
}
