import 'package:di_cqur/cubits/audit_logs/audit_log_cubit.dart';
import 'package:di_cqur/cubits/zone_label/zone_label_cubit.dart';
import 'package:di_cqur/repository/user_repo.dart';
import 'package:di_cqur/utils/app_bloc_observer.dart';
import 'package:di_cqur/utils/app_exports.dart';
import 'package:di_cqur/views/main_screen.dart';
import 'package:di_cqur/views/splash.dart';
import 'cubits/alarm/alarm_cubit.dart';
import 'ui/screens/commands/command_log_cubit.dart';
import 'cubits/controls/controls_cubit.dart';
import 'cubits/device_status/device_status_cubit.dart';
import 'cubits/panel_user_setting/panel_user_setting_cubit.dart';
import 'cubits/sim_detail/sim_detail_cubit.dart';
import 'cubits/sync_time/sync_time_cubit.dart';
import 'cubits/site/site_cubit.dart';
import 'cubits/theme_cubit/theme_cubit.dart';
import 'cubits/user/user_cubit.dart';
import 'cubits/permission/permission_cubit.dart';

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
