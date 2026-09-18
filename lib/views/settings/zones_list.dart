import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/settings/widget/appbar_with_subtitle.dart';
import 'package:di_cqur/views/settings/zone_setting.dart';
import '../../db/db_model/settings_model/zone_master_model.dart';
import '../../utils/short_popup.dart';

class ZonesList extends StatefulWidget {
  final String siteName;
  final String phoneNo;
  final int siteId; //  REQUIRED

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

    ///  Load via Cubit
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
        //title:  Text('Zones ${widget.siteName}' , softWrap: true,)
      ),

      body: BlocBuilder<ZoneCubit, ZoneState>(
        builder: (context, state) {
          /// LOADING
          if (state is ZoneLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          ///  ERROR
          if (state is ZoneError) {
            return Center(child: Text(state.message));
          }

          /// LOADED
          // if (state is ZoneLoaded) {
          //   final zones = state.zoneMap.values.toList()
          //     ..sort((a, b) =>
          //         (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));
          //
          //   if (zones.isEmpty) {
          //     return const Center(child: Text("No zones found"));
          //   }
          /// LOADED
          if (state is ZoneLoaded) {
            final zones = List<ZoneMasterModel>.from(state.zones)
              ..sort((a, b) => (a.zoneIndex ?? 0).compareTo(b.zoneIndex ?? 0));

            if (zones.isEmpty) {
              return const Center(child: Text("No zones found"));
            }
            return ListView.builder(
              itemCount: zones.length,
              itemBuilder: (context, index) {
                final zone = zones[index];

                final isEnabled = zone.isActive ?? false;

                return Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          isEnabled ? Icons.shield : Icons.shield_outlined,
                          color: isEnabled ? Colors.blueAccent : Colors.grey,
                        ),

                        title: Text(
                          zone.zoneLabel != null
                              ? zone.zoneLabel.toString()
                              : (zone.zoneName ?? "Zone"),
                        ),

                        onTap: isEnabled
                            ? () {
                                Navigator.push(
                                  context,
                                  PageTransition(
                                    type: PageTransitionType.rightToLeft,
                                    child: ZoneSettings(
                                      siteName: widget.siteName,
                                      phoneNo: widget.phoneNo,
                                      zoneNumber: zone.zoneIndex ?? index,
                                    ),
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
                  ),
                );
              },
            );
          }

          return const SizedBox();
        },
      ),
    );
  }
}
