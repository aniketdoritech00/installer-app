import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/switch_row_tile.dart';
import 'package:flutter/material.dart';

class ControlOperationModule extends StatefulWidget {
  const ControlOperationModule({super.key});

  @override
  State<ControlOperationModule> createState() => _ControlOperationModuleState();
}

class _ControlOperationModuleState extends State<ControlOperationModule> {
  bool isDisarmOn = false;
  bool isHooterOn = true;
  bool isZoneOn = true;
  String? armPanelValue;
  String? resetPanelValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,

      appBar: AppBar(
        title: const Text('Control Operations'),
        centerTitle: true,
        elevation: 0,
        // actions: [
        //   IconButton(icon: const Icon(Icons.more_vert), onPressed: () {}),
        // ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    primaryColor.commonOpacity(0.1),
                    primaryColor.commonOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: primaryColor.commonOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.security, color: primaryColor, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'System Control Panel',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Manage security and zone operations',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // const SizedBox(height: 24),
            //
            // // Panel Controls Section
            // Text(
            //   'Panel Controls',
            //   style: TextStyle(
            //     fontSize: 18,
            //     fontWeight: FontWeight.w600,
            //     color: Colors.grey.shade800,
            //   ),
            // ),
            const SizedBox(height: 8),
            // Text(
            //   'Configure system panel settings',
            //   style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            // ),
            //
            // const SizedBox(height: 16),
            //
            // // Dropdown Controls
            // _buildDropdownCard(
            //   context,
            //   title: 'ARM Panel',
            //   value: armPanelValue,
            //   hint: 'Select ARM mode',
            //   icon: Icons.lock,
            //   onChanged: (val) {
            //     setState(() => armPanelValue = val);
            //   },
            // ),
            //
            // const SizedBox(height: 12),
            //
            // _buildDropdownCard(
            //   context,
            //   title: 'RESET Panel',
            //   value: resetPanelValue,
            //   hint: 'Select reset option',
            //   icon: Icons.restart_alt,
            //   onChanged: (val) {
            //     setState(() => resetPanelValue = val);
            //   },
            // ),
            //
            // const SizedBox(height: 24),

            // Switch Controls Section
            Text(
              'System Controls',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Toggle system features and zones',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),

            const SizedBox(height: 16),

            // // Switch Controls
            // SwitchRowTile(
            //   title: 'DISARM Panel',
            //   subtitle: 'Temporarily disable security system',
            //   icon: Icons.lock_open,
            //   value: isDisarmOn,
            //   onChanged: (val) {
            //     setState(() => isDisarmOn = val);
            //   },
            //   showBackground: true,
            // ),
            SwitchRowTile(
              title: 'Hooter Control',
              subtitle: 'Enable/disable alarm sound',
              icon: Icons.speaker_phone_sharp,
              value: isHooterOn,
              onChanged: (val) {
                setState(() => isHooterOn = val);
              },
              showBackground: true,
            ),

            SwitchRowTile(
              title: 'Zone Management',
              subtitle: 'Toggle individual zones',
              icon: Icons.location_city,
              value: isZoneOn,
              onChanged: (val) {
                setState(() => isZoneOn = val);
              },
              showBackground: true,
            ),
          ],
        ),
      ),
    );
  }
}

