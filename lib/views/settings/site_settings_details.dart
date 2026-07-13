import 'package:di_cqur/db/db_model/create_site_model.dart';
import 'package:di_cqur/utils/short_popup.dart';
import 'package:di_cqur/views/settings/set_alarm_time.dart';
import 'package:di_cqur/views/settings/set_delay_time.dart';
import 'package:di_cqur/views/settings/show_panel_user_list.dart';
import 'package:di_cqur/views/settings/sync_time_page.dart';
import 'package:di_cqur/views/settings/zone_setting_menu.dart';
import 'package:di_cqur/widget/site_settings/change_passcode.dart';
import 'package:flutter/material.dart';
import 'package:page_transition/page_transition.dart';
import 'package:di_cqur/widget/site_settings/dial_count_setting.dart';
import 'package:di_cqur/widget/site_settings/switch_control_page.dart';
import 'change_protection_mode.dart';

class SiteSettingsDetails extends StatefulWidget {
  final SiteMasterModel site;
  const SiteSettingsDetails({super.key, required this.site});

  @override
  State<SiteSettingsDetails> createState() => _SiteSettingsDetailsState();
}

class _SiteSettingsDetailsState extends State<SiteSettingsDetails> {
  late final int siteId;

  @override
  void initState() {
    super.initState();
    final id = widget.site.id;
    if (id == null) {
      debugPrint(" site.id is NULL");
      /// Show error AFTER build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // (context, "Invalid site. Please reload.");
        Navigator.pop(context); // go back safely
      });

      return;
    }

    siteId = id;

    debugPrint(" siteId initialized: $siteId");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.site.siteName)),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              _buildMetricCard(
                icon: Icons.settings_input_antenna, // better for zones / system
                title: 'Zone Settings',
                value: 'Configure zoness',
                onTap: () {
                  final intZoneNumber = int.tryParse(widget.site.numberOfZone);

                  if (intZoneNumber == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Invalid zone number")),
                    );
                    return;
                  }

                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: ZoneSettingsMenu(
                        siteName: widget.site.siteName,
                        siteId: siteId,
                        phoneNo: widget.site.simNumber,
                        zoneNumber: intZoneNumber, //  your menu expects String
                      ),
                    ),
                  );
                },
              ),

              _buildMetricCard(
                icon: Icons.supervised_user_circle,
                title: 'Add New User',
                value: 'Add Panel User',
                //color: Colors.teal,
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: ShowPanelUserList(
                        siteName: widget.site.siteName,
                        simNumber: widget.site.simNumber,
                      ),
                    ),
                  );
                },
              ),

              // _buildMetricCard(
              //   icon: Icons.numbers,
              //   title: 'Registers Number',
              //   value: 'Update Numbers',
              //   onTap: () {
              //     Navigator.push(
              //       context,
              //       PageTransition(
              //         type: PageTransitionType.rightToLeft,
              //         child: UpdateNumbersPage(
              //           simNumber: widget.site.simNumber,
              //         ),
              //       ),
              //     );
              //   },
              //   // color: Colors.yellow[700]!,
              // ),
              _buildMetricCard(
                icon: Icons.supervised_user_circle,
                title: 'Dial Settings',
                value: 'Set dial count',
                //color: Colors.teal,
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: DialSettingsPage(
                        siteName: widget.site.siteName,
                        simNumber: widget.site.simNumber,
                      ),
                    ),
                  );
                },
              ),
              // _buildMetricCard(
              //   icon: Icons.warning_amber_rounded,
              //   title: 'Send message',
              //   value: 'System message',
              //   color: Colors.blueAccent,
              //   onTap: () {
              //
              //     Navigator.push(
              //       context,
              //       PageTransition(
              //         type: PageTransitionType.rightToLeft,
              //         child: SendSystemMessagePage(
              //           siteId: siteId,
              //           simNumber: widget.site.simNumber,
              //         ),
              //       ),
              //     );
              //   },
              // ),
              _buildMetricCard(
                icon: Icons.lock_reset_rounded,
                title: 'Change Protection Mode',
                value: 'Protection mode',
                color: Colors.blueAccent,
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: ProtectionModePage(
                        siteName: widget.site.siteName,
                        simNumber: widget.site.simNumber,
                      ),
                    ),
                  );
                },
              ),
              _buildMetricCard(
                icon: Icons.lock_reset_rounded,
                title: 'Change Passcode',
                value: '4-Digit PIN',
                color: Colors.blueAccent,
                onTap: widget.site.panelPin.isNotEmpty
                    ? () {
                        Navigator.push(
                          context,
                          PageTransition(
                            type: PageTransitionType.rightToLeft,
                            child: ChangePasscodePage(
                              siteName: widget.site.siteName,
                              panelPin: widget.site.panelPin,
                              simNumber: widget.site.simNumber,
                            ),
                          ),
                        );
                      }
                    : () {
                        showCallerIdMiniPopup(context, 'Caller ID Enabled');
                      },
              ),

              // _buildMetricCard(
              //   icon: Icons.message,
              //   title: 'Message Content',
              //   value: 'Not Updated',
              //   onTap: () {
              //     Navigator.push(
              //       context,
              //       PageTransition(
              //         type: PageTransitionType.rightToLeft,
              //         child: SmsProtocolUpdatePage(),
              //       ),
              //     );
              //   },
              //   //  color: Colors.green,
              // ),
              // _buildMetricCard(
              //   icon: Icons.event,
              //   title: 'Event Message',
              //   value: 'Not Updated',
              //   // color: Colors.blue,
              // ),
              // _buildMetricCard(
              //   icon: Icons.language,
              //   title: 'Panel Language',
              //   value: 'Not Updated',
              //   // color: Colors.purple,
              // ),
              // _buildMetricCard(
              //   icon: Icons.pin,
              //   title: 'Pin/Password',
              //   value: 'Not Updated',
              //   onTap: (){
              //     Navigator.push(
              //       context,
              //       PageTransition(
              //         type: PageTransitionType.rightToLeft,
              //         child: UpdatePasscodePage(),
              //       ),
              //     );
              //   }
              // color: Colors.teal,
              // ),
              // _buildMetricCard(
              //   icon: Icons.location_city,
              //   title: 'Zone Setting',
              //   value: 'SetUp zones',
              //   onTap: () {
              //     Navigator.push(
              //       context,
              //       PageTransition(
              //         type: PageTransitionType.rightToLeft,
              //         child: ZonesList(phoneNo: widget.site.simNumber, siteId: siteId,),
              //       ),
              //     );
              //   },
              //   //  color: Colors.green,
              // ),
              // _buildMetricCard(
              //   icon: Icons.location_city,
              //   title: 'Zone Label Update',
              //   value: 'Set Zone Name',
              //   onTap: () {
              //
              //       Navigator.push(
              //       context,
              //       PageTransition(
              //         type: PageTransitionType.rightToLeft,
              //         child: UpdateZoneLabelPage(
              //           phoneNo: widget.site.simNumber,
              //           siteId: siteId,
              //         ),
              //       ),
              //     );
              //     }
              //
              //   //  color: Colors.green,
              // ),
              _buildMetricCard(
                icon: Icons.message,
                title: 'Switch Control',
                value: 'Control Switches',
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: AutoSwitchControlPage(
                        siteName: widget.site.siteName,
                        simNumber: widget.site.simNumber,
                      ),
                    ),
                  );
                },
                //  color: Colors.green,
              ),
              _buildMetricCard(
                icon: Icons.message,
                title: 'SYNC TIME',
                value: 'Sync Device time',
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: SyncTimePage(simNumber: widget.site.simNumber),
                    ),
                  );
                },
                //  color: Colors.green,
              ),
              _buildMetricCard(
                icon: Icons.alarm,
                title: 'Alarm Time',
                value: 'Set Alarm Time',
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: SetAlarmTimePage(simNumber: widget.site.simNumber),
                    ),
                  );
                },
              ),
              _buildMetricCard(
                icon: Icons.timer,
                title: 'Entry / Exit Delay',
                value: 'Set Delay',
                onTap: () {
                  Navigator.push(
                    context,
                    PageTransition(
                      type: PageTransitionType.rightToLeft,
                      child: SetDelayPage(simNumber: widget.site.simNumber),
                    ),
                  );
                },
              ),
              // _buildMetricCard(
              //   icon: Icons.person,
              //   title: 'Update User',
              //   value: 'Ensure correct',
              //   onTap: () async {
              //     final cubit = context.read<UserCubit>();
              //
              //     final UserModel? user = await UserRepository().getById(
              //       1,
              //     ); // example
              //
              //     if (user == null) {
              //       ScaffoldMessenger.of(context).showSnackBar(
              //         const SnackBar(content: Text('User not found')),
              //       );
              //       return;
              //     }
              //     HapticFeedback.lightImpact();
              //     Navigator.push(
              //       context,
              //       PageTransition(
              //         type: PageTransitionType.rightToLeft,
              //         child: BlocProvider.value(
              //           value: cubit,
              //           child: UserFormPage(user: user),
              //         ),
              //       ),
              //     );
              //   },
              //  color: Colors.green,
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String title,
    required String value,
    Color? color, // optional override
    VoidCallback? onTap,
  }) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;

        final effectiveColor = color ?? scheme.primary;

        return Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            splashColor: effectiveColor.withValues(alpha: 0.2),
            highlightColor: effectiveColor.withValues(alpha: 0.1),
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.6),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: theme.brightness == Brightness.dark ? 0.15 : 0.05,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: effectiveColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: effectiveColor, size: 30),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
