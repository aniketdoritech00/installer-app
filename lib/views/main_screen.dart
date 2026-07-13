import 'package:di_cqur/views/health.dart';
import 'package:di_cqur/views/settings.dart';
import 'package:flutter/material.dart';

import '../widget/custome_bottom_navigation_bar.dart';
import 'alarms.dart';
import 'devices.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;

  const MainScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  static final List<Widget> _widgetOptions = <Widget>[
    Devices(),
    Alarms(),
    HealthScreen(),
    Settings(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _widgetOptions[_selectedIndex],
      bottomNavigationBar: CustomBottomNavigationBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onItemTapped,
      ),
    );
  }
}

// import 'package:di_cqur/views/control_operation_module.dart';
// import 'package:di_cqur/views/health.dart';
// import 'package:di_cqur/views/settings.dart';
// import 'package:flutter/material.dart';
// import '../widget/custome_bottom_navigation_bar.dart';
// import 'alarms.dart';
// import 'devices.dart';
//
// class MainScreen extends StatefulWidget {
//   const MainScreen({super.key});
//
//   @override
//   State<MainScreen> createState() => _MainScreenState();
// }
//
// class _MainScreenState extends State<MainScreen> {
//   int _selectedIndex = 0;
//
//   // Navigation pages corresponding to each tab
//   static final List<Widget> _widgetOptions = <Widget>[
//     //ControlScreen(),
//     Devices(),
//     //ControlOperationModule(),
//     Alarms(),
//     HealthScreen(),
//     //Settings()
//     Settings(),
//   ];
//
//   void _onItemTapped(int index) {
//     setState(() {
//       _selectedIndex = index;
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       // appBar: AppBar(
//       //   title: const Text('My App'),
//       // ),
//       body: Center(child: _widgetOptions.elementAt(_selectedIndex)),
//       bottomNavigationBar: CustomBottomNavigationBar(
//         selectedIndex: _selectedIndex,
//         onItemTapped: _onItemTapped,
//       ),
//     );
//   }
// }
