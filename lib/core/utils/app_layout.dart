import 'package:material_ui/material_ui.dart';

class AppLayout {
  static late double screenWidth;
  static late double screenHeight;
  static late double blockWidth;
  static late double blockHeight;

  static void init(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    screenWidth = mediaQuery.size.width;
    screenHeight = mediaQuery.size.height;
    blockWidth = screenWidth / 100;
    blockHeight = screenHeight / 100;
  }
}

// bool isLandscape =
//     AppLayout.screenWidth > AppLayout.screenHeight;
// width: isLandscape
// ? AppLayout.blockWidth * 60
// : AppLayout.blockWidth * 90

// MaterialApp(
// builder: (context, child) {
// AppLayout.init(context);
// final mq = MediaQuery.of(context);
//
// return MediaQuery(
// data: mq.copyWith(textScaleFactor: 1.0),
// child: child!,
// );
// },
// home: const HomeScreen(),
// );

// Padding(
// padding: EdgeInsets.symmetric(
// horizontal: AppLayout.blockWidth * 4,
// vertical: AppLayout.blockHeight * 2,
// ),
// )
// Text(
// "Hello",
// style: TextStyle(
// fontSize: AppLayout.blockWidth * 4,
// ),
// )

// Container(
// width: AppLayout.blockWidth * 80,   // 80% width
// height: AppLayout.blockHeight * 10, // 10% height
// )

// import 'package:flutter/material.dart';
// import 'utils/app_layout.dart';
//
// void main() {
//   runApp(const MyApp());
// }
//
// class MyApp extends StatelessWidget {
//   const MyApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       builder: (context, child) {
//         // INIT ONCE FOR ENTIRE APP
//         AppLayout.init(context);
//
//         return child!;
//       },
//       home: const HomeScreen(),
//     );
//   }
// }
