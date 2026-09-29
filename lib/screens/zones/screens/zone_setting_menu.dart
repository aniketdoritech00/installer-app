import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/site_settings/widgets/appbar_with_subtitle.dart';
import 'package:di_cqur/screens/zones/widgets/zone_property_setting.dart';
import 'package:di_cqur/screens/site_settings/widgets/card_tile.dart';
import 'package:di_cqur/screens/site_settings/widgets/system_message.dart';
import 'package:di_cqur/screens/zones/widgets/zone_label_update.dart';

class ZoneSettingsMenu extends StatelessWidget {
  final ScreenArgs args;

  ZoneSettingsMenu({
    super.key,
    ScreenArgs? args,
    String? siteName,
    int? siteId,
    String? phoneNo,
    int? zoneNumber,
  }) : args = args ??
            ScreenArgs(
              siteName: siteName,
              siteId: siteId,
              phoneNo: phoneNo,
              simNumber: phoneNo,
              zoneNumber: zoneNumber,
            );

  String get siteName => args.effectiveSiteName;
  int get siteId => args.effectiveSiteId;
  String get phoneNo => args.effectiveSimNumber;
  int get zoneNumber => args.effectiveZoneNumber;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Zone Settings Menu',
          subtitle: siteName,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          tile(
            context: context,
            icon: Icons.toggle_on,
            title: "Zone Property Setting",
            subtitle: "Manage Zone Property",
            isFirst: true,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ZonePropertySettingPage(
                    phoneNo: phoneNo,
                    siteId: siteId,
                    siteName: siteName,
                  ),
                ),
              );
            },
          ),
          tile(
            context: context,
            icon: Icons.edit,
            title: "Update Zone Label",
            subtitle: "Rename your zone",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UpdateZoneLabelPage(
                    siteName: siteName,
                    siteId: siteId,
                    phoneNo: phoneNo,
                  ),
                ),
              );
            },
          ),
          tile(
            context: context,
            icon: Icons.message,
            title: "Update zone Message",
            subtitle: "Send message to this SIM",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SendSystemMessagePage(
                    siteName: siteName,
                    siteId: siteId,
                    simNumber: phoneNo,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
