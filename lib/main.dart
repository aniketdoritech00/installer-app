import 'package:di_cqur/core/constants/app_navigation_key.dart';
import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/core/router/app_router.dart';
import 'package:di_cqur/core/services/alert_notification_service.dart';
import 'package:di_cqur/core/sync/foreground_sync_observer.dart';
import 'package:di_cqur/core/theme/app_theme.dart';
import 'package:di_cqur/core/utils/app_bloc_observer.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/audit_logs/cubits/audit_log_cubit.dart';
import 'package:di_cqur/screens/auth/cubits/permission_cubit.dart';
import 'package:di_cqur/screens/auth/cubits/user_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_logs/cubits/command_log_cubit.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/devices/devices_presentation.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';
import 'package:di_cqur/screens/settings/cubits/theme_cubit.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = AppBlocObserver();

  // Initialize GetIt dependencies & database asynchronously
  await initDependencies();

  // Initialize native alert notification channel & listener
  await AlertNotificationService.instance.init();

  // Initialize foreground lifecycle sync observer
  ForegroundSyncObserver.instance.init();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<PermissionCubit>.value(value: sl<PermissionCubit>()),
        BlocProvider<UserCubit>.value(value: sl<UserCubit>()..loadUsers()),
        BlocProvider<DeviceStatusCubit>.value(
          value: sl<DeviceStatusCubit>()..loadAll(),
        ),
        BlocProvider<AlarmCubit>.value(value: sl<AlarmCubit>()..loadAlerts()),
        BlocProvider<AlarmDevicesCubit>.value(
          value: sl<AlarmDevicesCubit>()..loadSiteSummaries(),
        ),
        BlocProvider<DevicesDashboardCubit>.value(
          value: sl<DevicesDashboardCubit>()..loadSites(),
        ),
        BlocProvider<AddDeviceCubit>(create: (_) => sl<AddDeviceCubit>()),
        BlocProvider<DeviceSettingsCubit>(
          create: (_) => sl<DeviceSettingsCubit>(),
        ),
        BlocProvider<DisabledDevicesCubit>(
          create: (_) => sl<DisabledDevicesCubit>(),
        ),
        BlocProvider<ControlCubit>.value(value: sl<ControlCubit>()),
        BlocProvider<ZoneCubit>.value(value: sl<ZoneCubit>()),
        BlocProvider<SyncTimeCubit>.value(value: sl<SyncTimeCubit>()),
        BlocProvider<AuditLogCubit>.value(value: sl<AuditLogCubit>()),
        BlocProvider<CommandLogCubit>.value(value: sl<CommandLogCubit>()),
        BlocProvider<CommandCubit>.value(value: sl<CommandCubit>()),
        BlocProvider<SimDetailCubit>.value(value: sl<SimDetailCubit>()),
        BlocProvider<PanelUserCubit>.value(value: sl<PanelUserCubit>()),
        BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        return MaterialApp.router(
          title: 'Installer',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: scaffoldMessengerKey,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          routerConfig: appRouter,
        );
      },
    );
  }
}
