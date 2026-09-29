import 'package:di_cqur/screens/site_settings/widgets/appbar_with_subtitle.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:di_cqur/data/models/settings_model/zone_master_model.dart';
import 'package:di_cqur/core/utils/app_exports.dart';

class ZoneEnableDisableScreen extends StatefulWidget {
  final String siteName;
  final String phoneNo;
  final int siteId;

  const ZoneEnableDisableScreen({
    super.key,
    required this.phoneNo,
    required this.siteId,
    required this.siteName,
  });

  @override
  State<ZoneEnableDisableScreen> createState() =>
      _ZoneEnableDisableScreenState();
}

class _ZoneEnableDisableScreenState extends State<ZoneEnableDisableScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<ZoneCubit>().loadZones(widget.siteId);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 [ZoneEnableDisableScreen] Resumed - Refreshing status");
      AppPreferences.reload();
      context.read<ZoneCubit>().loadZones(widget.siteId);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Zone Enable / Disable',
          subtitle: widget.siteName,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.select_all),
            tooltip: "Enable All",
            onPressed: () {
              context.read<ZoneCubit>().enableAll();
            },
          ),
          IconButton(
            icon: const Icon(Icons.block),
            tooltip: "Disable All",
            onPressed: () {
              context.read<ZoneCubit>().disableAll();
            },
          ),
        ],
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
            if (state.siteId != widget.siteId) {
              context.read<ZoneCubit>().loadZones(widget.siteId);
              return const Center(child: CircularProgressIndicator());
            }

            final zones = List<ZoneMasterModel>.from(state.zones);

            if (zones.isEmpty) {
              return const Center(child: Text("No zones found"));
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<ZoneCubit>().loadZones(widget.siteId);
              },
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: zones.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final zone = zones[i];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: colors.primary.commonOpacity(0.1),
                      child: Text(
                        "${zone.zoneIndex ?? 0}",
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      zone.zoneLabel != null
                          ? zone.zoneLabel.toString()
                          : (zone.zoneName ?? "Zone"),
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      (zone.isActive ?? false) ? "Enabled" : "Disabled",
                      style: TextStyle(
                        color: (zone.isActive ?? false)
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                    trailing: Switch(
                      value: zone.isActive ?? false,
                      activeColor: colors.primary,
                      onChanged: (value) {
                        context.read<ZoneCubit>().toggleZone(zone.id!, value);
                      },
                    ),
                  );
                },
              ),
            );
          }

          return const SizedBox();
        },
      ),
    );
  }
}
