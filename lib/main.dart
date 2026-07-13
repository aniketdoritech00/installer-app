import 'package:di_cqur/cubits/audit_logs/audit_log_cubit.dart';
import 'package:di_cqur/permission_handler.dart';
import 'package:di_cqur/repository/device_status_log.dart';
import 'package:di_cqur/repository/sim_details_repo.dart';
import 'package:di_cqur/repository/user_repo.dart';
import 'package:di_cqur/service/alert_notification_service.dart';
import 'package:di_cqur/service/sms_listing_service.dart';
import 'package:di_cqur/shared_preference/app_preferences.dart';
import 'package:di_cqur/views/main_screen.dart';
import 'package:di_cqur/views/splash.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import 'app_theme.dart';
import 'constaints/app_navigation_key.dart';
import 'core/app_config.dart';
import 'core/schedule_prefs.dart';
import 'cubits/alarm/alarm_cubit.dart';
import 'cubits/audit_logs/audit_log_cubit.dart';
import 'cubits/command_log/command_log_cubit.dart';
import 'cubits/controls/controls_cubit.dart';
import 'cubits/device_status/device_status_cubit.dart';
import 'cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'cubits/sim_detail/sim_detail_cubit.dart';
import 'cubits/site/site_cubit.dart';
import 'cubits/theme_cubit/theme_cubit.dart';
import 'cubits/user/user_cubit.dart';
import 'cubits/zone_lable/zone_lable_cubit.dart';
import 'db/db_helper/helper.dart';
import 'db/db_helper/load_db.dart';


@pragma("vm:entry-point")
void overlayMain() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: OverlayAlertScreen(),
    ),
  );
}

class OverlayAlertScreen extends StatefulWidget {
  const OverlayAlertScreen({super.key});
  @override
  State<OverlayAlertScreen> createState() => _OverlayAlertScreenState();
}

class _OverlayAlertScreenState extends State<OverlayAlertScreen> {
  String message = '';
  String sender = '';

  @override
  void initState() {
    super.initState();
    // Listen for data sent via shareData()
    FlutterOverlayWindow.overlayListener.listen((event) {
      if (event != null && event is Map) {
        setState(() {
          message = event['message'] ?? '';
          sender = event['sender'] ?? '';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.red[900],
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.white,
              size: 80,
            ),
            const SizedBox(height: 16),
            const Text(
              'EMERGENCY ALERT',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (sender.isNotEmpty)
              Text(
                'From: $sender',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 12,
                ),
              ),
              onPressed: () => FlutterOverlayWindow.closeOverlay(),
              child: const Text(
                'DISMISS',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// await AppDatabase.instance.resetDatabase();
// final db = await AppDatabase.instance.database;
// final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
// print("Tables in DB: $tables");

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppPreferences.init();
  //final simDetailCubit = SimDetailCubit();
  /// check if overlay permission is granted
  //final bool status = await FlutterOverlayWindow.isPermissionGranted();
  //await NotificationService.instance.init();
  // await initNotifications();
  /// request overlay permission
  /// it will open the overlay settings page and return `true` once the permission granted.
  //final bool status = await FlutterOverlayWindow.requestPermission();
  //await AppDatabase.instance.resetDatabase();
  // 2. Initialize the database
  // This triggers the _initDB() logic and table creation
  await Future.wait([
    AppConfig.init(),
    AppDatabase.instance.database,
    LoadDB.database,
  ]);
  //await SchedulePrefs.clearSchedules("9559763026");
  //await SmsService(simDetailCubit).startListening();
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => UserCubit(UserRepository())..loadUsers()),
        BlocProvider(create: (_) => DeviceStatusCubit()..loadAll()),
        BlocProvider(create: (_) => CommandLogCubit()),
        BlocProvider(create: (context) => ControlCubit(CommandLogCubit())),

        BlocProvider(create: (_) => AuditLogCubit()),
        BlocProvider(create: (context) => SiteCubit()..loadSites()),
        BlocProvider(create: (_) => SimDetailCubit()),
        BlocProvider(create: (_) => ZoneCubit()),
        BlocProvider(create: (_) => ThemeCubit()),
        BlocProvider(create: (_) => PanelUserCubit(CommandLogCubit())),
        BlocProvider(create: (_) => AlarmCubit()),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const _channel = MethodChannel('alert_channel');

  @override
  void initState() {
    super.initState();
    _setupAlertListener();
    _checkInitialLaunchAlert(); // catches cold-start race
  }

  Future<void> _checkInitialLaunchAlert() async {
    final result = await _channel.invokeMethod<String>('getInitialAlert');
    if (result != null) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 1)),
      );
    }
  }
  void _setupAlertListener() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openAlertPage') {
        final message = call.arguments as String;
        // Use the navigator key, not local context —
        // works even right after a cold start

        navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 1)),
          (route) => false,
        );
      }
    });
  }

  // MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        //smsService.startListening(context);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'DI-CQUR',
          navigatorKey: navigatorKey,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: PermissionGate(), //SplashScreen(),
        );
      },
    );
  }
}
