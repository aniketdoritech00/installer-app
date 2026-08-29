import 'package:di_cqur/cubits/audit_logs/audit_log_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/repository/user_repo.dart';
import 'package:di_cqur/utils/app_bloc_observer.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/main_screen.dart';
import 'package:di_cqur/views/splash.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'cubits/alarm/alarm_cubit.dart';
import 'cubits/controls/controls_cubit.dart';
import 'cubits/device_status/device_status_cubit.dart';
import 'cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'cubits/sim_detail/sim_detail_cubit.dart';
import 'cubits/sync_time/sync_time_cubit.dart';
import 'cubits/site/site_cubit.dart';
import 'cubits/theme_cubit/theme_cubit.dart';
import 'cubits/user/user_cubit.dart';
import 'cubits/permission/permission_cubit.dart';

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

class _OverlayAlertScreenState extends State<OverlayAlertScreen>
    with SingleTickerProviderStateMixin {
  String message = 'Emergency Alert Detected';
  String sender = '';
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Listen for data sent via shareData()
    FlutterOverlayWindow.overlayListener.listen((event) {
      if (event != null && event is Map) {
        setState(() {
          message = event['message'] ?? 'Emergency Alert Detected';
          sender = event['sender'] ?? 'Security System';
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.red.shade900, Colors.red.shade800, Colors.black],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 🚨 Pulsing Warning Icon (Looping)
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.commonOpacity(0.15),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.commonOpacity(0.4),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.warning_rounded,
                    color: Colors.white,
                    size: 80,
                  ),
                ),
              ),

              const SizedBox(height: 40),

              const Text(
                'EMERGENCY ALERT',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(height: 32),

              // 💬 Message Details Card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.commonOpacity(0.1),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.commonOpacity(0.15)),
                  ),
                  child: Column(
                    children: [
                      if (sender.isNotEmpty) ...[
                        Text(
                          'SOURCE: $sender',
                          style: TextStyle(
                            color: Colors.white.commonOpacity(0.6),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 60),

              // 🔕 Dismiss Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 50),
                child: SizedBox(
                  width: double.infinity,
                  height: 64,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.red.shade900,
                      elevation: 10,
                      shadowColor: Colors.black.commonOpacity(0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: () => FlutterOverlayWindow.closeOverlay(),
                    child: const Text(
                      'DISMISS ALERT',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
              Text(
                "DI-CQUR SECURITY SYSTEM",
                style: TextStyle(
                  color: Colors.white.commonOpacity(0.24),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = AppBlocObserver();
  AppPreferences.init();
  await Future.wait([
    AppConfig.init(),
    AppDatabase.instance.database,
    LoadDB.database,
  ]);
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => PermissionCubit()),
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
        BlocProvider(create: (_) => SyncTimeCubit()),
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
    _checkInitialLaunchAlert();
  }

  Future<void> _checkInitialLaunchAlert() async {
    final result = await _channel.invokeMethod<String>('getInitialAlert');
    if (result != null) {
      coldStartAlertPayload = result;
    }
  }

  void _performNavigation() {
    if (navigatorKey.currentState != null) {
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainScreen(initialIndex: 1)),
        (route) => false,
      );
    } else {
      Future.delayed(const Duration(milliseconds: 500), _performNavigation);
    }
  }

  void _setupAlertListener() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openAlertPage') {
        _performNavigation();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'DI-CQUR',
          navigatorKey: navigatorKey,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: const SplashScreen(),
        );
      },
    );
  }
}
