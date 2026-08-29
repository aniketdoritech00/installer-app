import 'package:di_cqur/ui/screens/devices/devices_screen.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/health.dart';
import 'package:di_cqur/views/settings.dart';
import 'package:flutter/material.dart';
import '../widget/custome_bottom_navigation_bar.dart';
import '../ui/screens/alarms/alarms_screen.dart';

import 'package:di_cqur/utils/app_confirmation_popup.dart';
import 'package:flutter/services.dart';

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
    const DevicesScreen(),
    const AlarmsScreen(),
    const HealthScreen(),
    const Settings(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _handleExit() async {
    final shouldExit = await showAppConfirmationDialog(
      context: context,
      title: 'Exit App',
      message: 'Are you sure you want to close the app?',
      okText: 'Exit',
      cancelText: 'Cancel',
      icon: Icons.exit_to_app_rounded,
      primaryColor: Colors.red,
    );

    if (shouldExit == true) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        if (_selectedIndex != 0) {
          setState(() {
            _selectedIndex = 0;
          });
        } else {
          await _handleExit();
        }
      },
      child: CustomScaffold(
        showBackButton: false,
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
      ),
    );
  }
}
