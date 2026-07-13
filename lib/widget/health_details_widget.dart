import 'package:di_cqur/widget/quick_controll_button.dart';
import 'package:flutter/material.dart';

import 'package:di_cqur/widget/zone_details_in_health.dart';


Widget healthDetailsCard(BuildContext context) {
  return SingleChildScrollView(
    child: Container(
      //margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child:
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick Control Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF2979FF).withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quick Control',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF2979FF),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2979FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'SYNC',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                QuickControlButton(
                  onPressed: (){
                    print('button pressed');
                  },
                ),
              ],
            ),
          ),
    
          const SizedBox(height: 20),
    
          // Health Details Section
          Text(
            'Health Details',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Real-time system status and power information',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
    
          const SizedBox(height: 16),
    
          // Health Metrics Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              _buildMetricCard(
                icon: Icons.power,
                title: 'Main Power',
                value: 'Not Updated',
                color: Colors.orange,
              ),
              _buildMetricCard(
                icon: Icons.solar_power,
                title: 'Solar Power',
                value: 'Not Updated',
                color: Colors.yellow[700]!,
              ),
              _buildMetricCard(
                icon: Icons.battery_charging_full,
                title: 'Battery',
                value: 'Not Updated',
                color: Colors.green,
              ),
              _buildMetricCard(
                icon: Icons.signal_cellular_alt,
                title: 'Signal',
                value: 'Not Updated',
                color: Colors.blue,
              ),
              _buildMetricCard(
                icon: Icons.security,
                title: 'System Status',
                value: 'Not Updated',
                color: Colors.purple,
              ),
              _buildMetricCard(
                icon: Icons.device_hub,
                title: 'Zones',
                value: '4 Active',
                color: Colors.teal,
              ),
            ],
          ),
    
          const SizedBox(height: 24),
    
          // Zone Status Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Zone Status',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '4 Zones',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  child: ZoneListView(context),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildMetricCard({
  required IconData icon,
  required String title,
  required String value,
  required Color color,
}) {
  return Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey[200]!),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.03),
          blurRadius: 8,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    padding: const EdgeInsets.all(12 ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: value == 'Not Updated' ? Colors.red[50] : Colors.green[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: value == 'Not Updated' ? Colors.red[100]! : Colors.green[100]!,
                ),
              ),
              child: Text(
                value == 'Not Updated' ? 'Offline' : 'Online',
                style: TextStyle(
                  color: value == 'Not Updated' ? Colors.red[400] : Colors.green[400],
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
      ],
    ),
  );
}

// import 'package:di_cqur/widget/quick_control_button.dart';
// import 'package:di_cqur/widget/text_row_widget_for_health.dart';
// import 'package:di_cqur/widget/zone_details_in_health.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
//
// import 'headings.dart';
// Widget healthDetailsCard(BuildContext context) {
//   return
//     Padding(
//       padding: const EdgeInsets.all(12),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.center,
//         children: [
//           Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               headingWidget(heading: 'Quick Control'),
//
//               const SizedBox(height: 8),
//               headingWithCircleButton(
//                 onPressed: () {},
//                 buttonLabel: 'SYNC HEALTH',
//               ),
//
//               const SizedBox(height: 16),
//               headingWidget(heading: 'Health Details'),
//
//             ],
//           ),
//
//           const SizedBox(height: 8),
//           labeledTextField(
//             heading: "Main POWER",
//             text: "Not Updated",
//             icon: Icons.power,
//           ),
//           labeledTextField(
//             heading: "Solar POWER",
//             text: "Not Updated",
//             icon: Icons.solar_power,
//           ),
//           labeledTextField(
//             heading: "Battery",
//             text: "Not Updated",
//             icon: Icons.battery_unknown_rounded,
//           ),
//           labeledTextField(
//             heading: "Signal",
//             text: "Not Updated",
//             icon: Icons.signal_cellular_alt,
//           ),
//           labeledTextField(
//             heading: "System Status",
//             text: "Not Updated",
//             icon: Icons.security,
//           ),
//
//           const SizedBox(height: 16),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: const [
//               Text(
//                 "Zone",
//                 style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//               ),
//               Text(
//                 "Zone Status",
//                 style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 8),
//
//           /// 👇 FIX: Give ListView a height
//           SizedBox(
//             height: 200,
//             child: ZoneListView(context),
//           ),
//         ],
//       ),
//     );
//  // );
// }

//
// Widget healthDetailsCard(BuildContext context) {
//   return Column(
//     children: [
//       headingWidget(heading: 'Quick Control'),
//       headingWithCircleButton(onPressed: () {}, buttonLabel: 'SYNC HEALTH'),
//       headingWidget(heading: 'Health Details'),
//       labeledTextField(
//         heading: "Main POWER",
//         text: "Not Updated",
//         icon: Icons.power,
//       ),
//       labeledTextField(
//         heading: "Solar POWER",
//         text: "Not Updated",
//         icon: Icons.solar_power,
//       ),
//       labeledTextField(
//         heading: "Battery",
//         text: "Not Updated",
//         icon: Icons.battery_unknown_rounded,
//       ),
//       labeledTextField(
//         heading: "Signal",
//         text: "Not Updated",
//         icon: Icons.signal_cellular_alt,
//       ),
//       labeledTextField(
//         heading: "System Status",
//         text: "Not Updated",
//         icon: Icons.security,
//       ),
//       Row(
//         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//         children: [
//           Text(
//             "Zone",
//             style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//           ),
//           Text(
//             "Zone Status",
//             style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//           ),
//         ],
//       ),
//       Expanded(child: ZoneListView(context)),
//     ],
//   );
// }
