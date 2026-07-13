//
// import 'package:di_cqur/views/settings/site_settings_details.dart';
// import 'package:flutter/material.dart';
// import 'package:page_transition/page_transition.dart';
//
// import '../../widget/headings.dart';
//
// class SiteSetting extends StatelessWidget {
//   const SiteSetting({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: Text("Site  Setting"),),
//       body:ListView.builder(
//         scrollDirection: Axis.vertical,
//         itemCount: 6,
//         itemBuilder: (context, index) {
//
//           return Card(
//             elevation: 2,
//             margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: ListTile(
//               onTap: () {
//                 Navigator.push(
//                   context,
//                   PageTransition(
//                     type: PageTransitionType.rightToLeft,
//                     child: SiteSettingsDetails(),
//                   ),
//                 );
//               },
//               leading: Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: Colors.blue.withOpacity(0.1),
//                   shape: BoxShape.circle,
//                 ),
//                 child: const Icon(
//                   Icons.cloud_circle_outlined,
//                   color: Colors.blue,
//                 ),
//               ),
//               title: headingWidget(heading: "User Name"),
//               subtitle: normalTextWidget(heading: "Device name"),
//               trailing: const Icon(Icons.chevron_right),
//             ),
//           );
//         },
//       ),
//     );
//   }
// }
