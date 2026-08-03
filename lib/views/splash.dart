import 'package:di_cqur/cubits/device_status/device_status_cubit.dart';
import 'package:di_cqur/views/main_screen.dart';
import 'package:di_cqur/views/passcode_screen.dart';
import 'package:di_cqur/views/user_register_update.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';

import '../constants/app_navigation_key.dart';
import '../cubits/alarm/alarm_cubit.dart';
import '../cubits/controls/controls_cubit.dart';
import '../cubits/panel_user_setting/panel_user_setting_cubit.dart';
import '../cubits/sim_detail/sim_detail_cubit.dart';
import '../repository/auth_db_service.dart';
import '../service/sms_listing_service.dart';
import 'auth_gatway.dart';
import 'biometric_authentication.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Biometric Auth Demo',
      theme: ThemeData(primarySwatch: Colors.deepPurple, useMaterial3: true),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _showBiometric = false;
  String? storedPasscode;
  @override
  void initState() {
    super.initState();
    // Show biometric after a short delay
    final simCubit = context.read<SimDetailCubit>();
    final deviceCubit = context.read<DeviceStatusCubit>();
    final controlCubit = context.read<ControlCubit>();
    final panelUserCubit = context.read<PanelUserCubit>();
    final alarmCubit = context.read<AlarmCubit>();
    SmsService().startListening(
      simCubit,
      deviceCubit,
      controlCubit,
      panelUserCubit,
      alarmCubit,
    );
    _loadPasscode();
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() => _showBiometric = true);
    });
  }

  Future<void> _loadPasscode() async {
    storedPasscode = await AuthDbService.getStoredPasscode();
    setState(() {});
  }
  // Future<void> _registerUser() async {
  //   final ok = await Navigator.push(
  //     context,
  //     MaterialPageRoute(builder: (_) => const UserFormPage()),
  //   );
  //   if (ok) _loadPasscode();
  // }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        SystemNavigator.pop();
      },
      child: Scaffold(
        body: _showBiometric
            ? AuthGatewayScreen(
          onAuthSuccess: () {
            // Check if we launched from a cold-start alert
            final int targetIndex = (coldStartAlertPayload != null) ? 1 : 0;
            if (coldStartAlertPayload != null) {
              debugPrint("Navigating to Alarms tab due to cold-start alert");
              coldStartAlertPayload = null; // consume it
            }

            Navigator.pushReplacement(
              context,
              PageTransition(
                type: PageTransitionType.rightToLeft,
                child: MainScreen(initialIndex: targetIndex),
              ),
            );
          },
        )
            : Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.deepPurple),
              const SizedBox(height: 20),
              Text(
                'Loading...',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
