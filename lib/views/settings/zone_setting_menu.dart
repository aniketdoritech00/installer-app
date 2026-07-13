import 'package:di_cqur/views/settings/widgte/appbar_with_subtitle.dart';
import 'package:di_cqur/views/settings/widgte/zone_property_setting.dart';
import 'package:flutter/material.dart';

import '../../widget/site_settings/card_tile.dart';
import '../../widget/site_settings/system_message.dart';
import '../../widget/site_settings/zone_lable_update.dart';

class ZoneSettingsMenu extends StatelessWidget {
  final String siteName;
  final int siteId;
  final String phoneNo;
  final int zoneNumber;

  const ZoneSettingsMenu({
    super.key,
    required this.siteName,
    required this.phoneNo,
    required this.zoneNumber,
    required this.siteId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppBarTitleWithSubtitle(
          title: 'Zone Settings Menu  ',
          subtitle: siteName,
        ),
      ),

      //AppBar(title: Text("Zone Settings $siteName" , softWrap: true,)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Zone Settings
          tile(
            context: context,
            icon: Icons.toggle_on,
            title: "Zone Property Setting", //"Zone Enable / Disable",
            subtitle: "Manage Zone Property", //"Manage zone status",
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
                  //     ZoneEnableDisableScreen(
                  //   siteName: siteName,
                  //   siteId: siteId,
                  //   phoneNo: phoneNo,
                  // ),
                ),
              );
            },
          ),

          // Update Label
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

          // Send Message
          tile(
            context: context,
            icon: Icons.message,
            title: "Send System Message",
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

          // Zones List
          // tile(
          //   context: context,
          //   icon: Icons.list,
          //   title: "Zones List",
          //   subtitle: "View all zones",
          //   isLast: true,
          //   onTap: () {
          //     Navigator.push(
          //       context,
          //       MaterialPageRoute(
          //         builder: (_) => ZonesList(
          //           siteName: siteName,
          //           phoneNo: phoneNo,
          //           siteId: siteId,
          //         ),
          //       ),
          //     );
          //   },
          // ),
        ],
      ),
    );
  }

  //  Paste your tile() method here or make it global
}
