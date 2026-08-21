import 'package:di_cqur/ui/screens/devices/devices_screen.dart';
import 'package:di_cqur/views/health.dart';
import 'package:di_cqur/views/settings.dart';
import 'package:flutter/material.dart';
import '../widget/custome_bottom_navigation_bar.dart';
import '../ui/screens/alarms/alarms_screen.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;

  const MainScreen({super.key, this.initialIndex = 0});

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
    DevicesScreen(),
    AlarmsScreen(),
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
      body: Stack(
        children: [
          _widgetOptions[_selectedIndex],
          Positioned(
            bottom: 00,
            left: 0,
            right: 0,
            child: CustomBottomNavigationBar(
              selectedIndex: _selectedIndex,
              onItemTapped: _onItemTapped,
            ),
          ),
        ],
      ),
    );
  }
}
