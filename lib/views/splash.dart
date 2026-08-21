import 'package:di_cqur/cubits/alarm/alarm_cubit.dart';
import 'package:di_cqur/cubits/controls/controls_cubit.dart';
import 'package:di_cqur/cubits/device_status/device_status_cubit.dart';
import 'package:di_cqur/cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'package:di_cqur/cubits/sim_detail/sim_detail_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/cubits/sync_time/sync_time_cubit.dart';
import 'package:di_cqur/service/sms_listing_service.dart';
import 'package:di_cqur/views/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:page_transition/page_transition.dart';

import '../constants/app_navigation_key.dart';
import '../repository/auth_db_service.dart';
import 'auth_gateway.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Biometric Auth Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.deepPurple),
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
  bool _isInitializing = true;
  bool _showAuthentication = false;

  late final SmsService _smsService;

  @override
  void initState() {
    super.initState();

    _smsService = SmsService();

    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      await Future.wait([_loadPasscode(), _startSmsListener()]);

      if (!mounted) return;

      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      setState(() {
        _isInitializing = false;
        _showAuthentication = true;
      });
    } catch (error, stackTrace) {
      debugPrint('Splash initialization error: $error\n$stackTrace');

      if (!mounted) return;

      setState(() {
        _isInitializing = false;
        _showAuthentication = true;
      });
    }
  }

  Future<void> _loadPasscode() async {
    try {
      await AuthDbService.getStoredPasscode();
    } catch (error, stackTrace) {
      debugPrint('Failed to load passcode: $error\n$stackTrace');
    }
  }

  Future<void> _startSmsListener() async {
    final simCubit = context.read<SimDetailCubit>();
    final deviceCubit = context.read<DeviceStatusCubit>();
    final controlCubit = context.read<ControlCubit>();
    final panelUserCubit = context.read<PanelUserCubit>();
    final alarmCubit = context.read<AlarmCubit>();
    final zoneCubit = context.read<ZoneCubit>();
    final syncTimeCubit = context.read<SyncTimeCubit>();

    _smsService.startListening(
      simCubit,
      deviceCubit,
      controlCubit,
      panelUserCubit,
      alarmCubit,
      zoneCubit,
      syncTimeCubit,
    );
  }

  void _handleAuthenticationSuccess() {
    if (!mounted) return;

    final bool hasColdStartAlert = coldStartAlertPayload != null;

    final int targetIndex = hasColdStartAlert ? 1 : 0;

    if (hasColdStartAlert) {
      debugPrint('Cold-start alert detected. Opening Alarms tab.');

      coldStartAlertPayload = null;
    }

    Navigator.of(context).pushReplacement(
      PageTransition(
        type: PageTransitionType.rightToLeft,
        child: MainScreen(initialIndex: targetIndex),
      ),
    );
  }

  @override
  void dispose() {
    /*
     * If SmsService exposes a stopListening/dispose method,
     * call it here.
     *
     * Example:
     *
     * _smsService.stopListening();
     */
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: colors.surface,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: _showAuthentication
              ? AuthGatewayScreen(
                  key: const ValueKey('authentication'),
                  isFirstIn: true,
                  onAuthSuccess: _handleAuthenticationSuccess,
                )
              : _buildLoadingScreen(context),
        ),
      ),
    );
  }

  Widget _buildLoadingScreen(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      key: const ValueKey('loading'),
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.primary.withValues(alpha: 0.08), colors.surface],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primaryContainer,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: colors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Loading...',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Preparing your secure session',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
