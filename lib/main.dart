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
  
  // Await SharedPreferences init
  await AppPreferences.init();
  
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

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  static const _channel = MethodChannel('alert_channel');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupAlertListener();
    _checkInitialLaunchAlert();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint("🚀 App Resumed - Triggering Global Data Refresh");
      _refreshAllData();
    }
  }

  void _refreshAllData() async {
    try {
      // 0. Reload preferences to pick up background changes
      await AppPreferences.reload();

      // 1. Refresh Device Cards / Dashboard
      context.read<DeviceStatusCubit>().loadAll();

      // 2. Refresh Alarm History
      context.read<AlarmCubit>().loadAlerts();

      // 3. Refresh Site List
      context.read<SiteCubit>().loadSites();

      // 4. Refresh Active Control Screen (if open)
      final controlCubit = context.read<ControlCubit>();
      final String? currentPhone =
          controlCubit.state.lastUpdatedPhone ?? controlCubit.phoneNumber;
      if (currentPhone != null && currentPhone.isNotEmpty) {
        controlCubit.loadStatus(phoneNo: currentPhone);
      }

      // 5. Refresh Active Zones (if open)
      final zoneCubit = context.read<ZoneCubit>();
      if (zoneCubit.state is ZoneLoaded) {
        final siteId = (zoneCubit.state as ZoneLoaded).siteId;
        if (siteId != null) {
          zoneCubit.loadZones(siteId!);
        }
      }

      // 6. Refresh Panel Users (if open)
      final panelUserCubit = context.read<PanelUserCubit>();
      final panelPhone = panelUserCubit.state.lastUpdatedPhone;
      if (panelPhone != null && panelPhone.isNotEmpty) {
        panelUserCubit.loadUsers(panelPhone);
      }

      // 7. Refresh Sync Statuses (for delay, time, etc.)
      if (currentPhone != null && currentPhone.isNotEmpty) {
        final syncCubit = context.read<SyncTimeCubit>();
        for (final type in ConfigType.values) {
          syncCubit.checkStatus(currentPhone, type);
        }
      }

      debugPrint("✅ Global Refresh Completed");
    } catch (e) {
      debugPrint("❌ Global Refresh Failed: $e");
    }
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
