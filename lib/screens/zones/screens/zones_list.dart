import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/zones/screens/zone_setting.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/core/utils/short_popup.dart';
import 'package:di_cqur/core/utils/zone_fault.dart';

class ZonesList extends StatefulWidget {
  final String siteName;
  final String phoneNo;
  final int siteId;

  const ZonesList({
    super.key,
    required this.siteName,
    required this.phoneNo,
    required this.siteId,
  });

  @override
  State<ZonesList> createState() => _ZonesListState();
}

class _ZonesListState extends State<ZonesList> {
  @override
  void initState() {
    super.initState();
    context.read<ZoneCubit>().loadZones(widget.siteId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Zones',
          subtitle: widget.siteName,
        ),
      ),
      body: BlocBuilder<ZoneCubit, ZoneState>(
        builder: (context, state) {
          if (state is ZoneLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is ZoneError) {
            return Center(child: Text(state.message));
          }

          if (state is ZoneLoaded) {
            final zones = List<ZoneMasterModel>.from(state.zones)
              ..sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));

            if (zones.isEmpty) {
              return const Center(child: Text("No zones found"));
            }
            return ListView(
              children: [
                if (zones.isNotEmpty) ...[
                  const _ZoneSectionHeader(title: 'Zones'),
                  ...zones.map((zone) {
                    final isEnabled = zone.isActive ?? false;
                    final zoneIndex = zone.zoneIndex ?? 0;
                    final label = zone.zoneLabel?.trim();
                    final faultType = ZoneFault.typeFromStatusMessage(
                      zone.zoneMessage,
                    );
                    final faultDetails = (zone.zoneMessage ?? '')
                        .split('->')
                        .skip(1)
                        .join('->')
                        .trim();
                    return Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            faultType != null
                                ? Icons.warning_amber_rounded
                                : (isEnabled
                                      ? Icons.shield
                                      : Icons.shield_outlined),
                            color: faultType != null
                                ? Colors.deepOrange
                                : (isEnabled ? Colors.blueAccent : Colors.grey),
                          ),
                          title: Text(
                            label != null && label.isNotEmpty
                                ? label
                                : (zone.zoneName ?? 'Zone $zoneIndex'),
                          ),
                          subtitle: faultType == null
                              ? null
                              : Text(
                                  [
                                    'Fault - ${faultType[0]}${faultType.substring(1).toLowerCase()}',
                                    if (faultDetails.isNotEmpty) faultDetails,
                                  ].join(' · '),
                                  style: const TextStyle(
                                    color: Colors.deepOrange,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                          onTap: isEnabled
                              ? () {
                                  context.pushScreen(
                                    ZoneSettings(
                                      siteName: widget.siteName,
                                      phoneNo: widget.phoneNo,
                                      zoneNumber: zoneIndex,
                                    ),
                                  );
                                }
                              : () {
                                  showCallerIdMiniPopup(
                                    context,
                                    'Zone Disabled',
                                    actionMassage: 'Please enable zone',
                                  );
                                },
                        ),
                        const Divider(thickness: 1, height: 1),
                      ],
                    );
                  }),
                ],
              ],
            );
          }

          return const SizedBox();
        },
      ),
    );
  }
}

class _ZoneSectionHeader extends StatelessWidget {
  final String title;

  const _ZoneSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
