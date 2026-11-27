import 'package:di_cqur/core/app_config.dart';
import 'package:di_cqur/core/helper/alarm_save_helper.dart';
import 'package:di_cqur/core/helper/device_control.dart';
import 'package:di_cqur/core/helper/status_save_helper.dart';
import 'package:di_cqur/core/preferences/app_preferences.dart';
import 'package:di_cqur/core/services/command_dispatcher.dart';
import 'package:di_cqur/core/services/panel_command_service.dart';
import 'package:di_cqur/core/services/send_command_service.dart';
import 'package:di_cqur/data/data_sources/local/command_local_data_source.dart';
import 'package:di_cqur/data/repositories/command_repository_impl.dart';
import 'package:di_cqur/domain/repositories/command_repository.dart';
import 'package:di_cqur/domain/use_cases/command/cancel_panel_commands_use_case.dart';
import 'package:di_cqur/domain/use_cases/command/enqueue_command_use_case.dart';
import 'package:di_cqur/domain/use_cases/command/watch_command_use_case.dart';
import 'package:di_cqur/domain/use_cases/user/verify_passcode_use_case.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/data/data_sources/local/alarm_local_datasource.dart';
import 'package:di_cqur/data/data_sources/local/control_local_datasource.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/helper.dart';
import 'package:di_cqur/data/data_sources/local/db/db_helper/load_db.dart';
import 'package:di_cqur/data/data_sources/local/panel_user_local_datasource.dart';
// Data Sources
import 'package:di_cqur/data/data_sources/local/site_local_datasource.dart';
import 'package:di_cqur/data/data_sources/local/user_local_datasource.dart';
import 'package:di_cqur/data/data_sources/local/zone_local_datasource.dart';
import 'package:di_cqur/data/data_sources/remote/sms_telephony_datasource.dart';
import 'package:di_cqur/domain/repositories/alarm_repository.dart'
    as domain_alarm;
import 'package:di_cqur/domain/repositories/app_setting_repository.dart';
import 'package:di_cqur/domain/repositories/audit_log_repository.dart';
import 'package:di_cqur/domain/repositories/command_log_repository.dart';
import 'package:di_cqur/domain/repositories/control_repository.dart';
import 'package:di_cqur/domain/repositories/panel_user_repository.dart'
    as domain_panel;
import 'package:di_cqur/domain/repositories/sim_detail_repository.dart';
// Domain Repositories Contracts & Implementations
import 'package:di_cqur/domain/repositories/site_repository.dart';
import 'package:di_cqur/domain/repositories/user_repository.dart'
    as domain_user;
import 'package:di_cqur/domain/repositories/zone_repository.dart';
import 'package:di_cqur/domain/use_cases/alarm/acknowledge_alarm_use_case.dart';
import 'package:di_cqur/domain/use_cases/alarm/get_alarms_use_case.dart';
import 'package:di_cqur/domain/use_cases/control/get_device_status_use_case.dart';
import 'package:di_cqur/domain/use_cases/control/send_arm_command_use_case.dart';
import 'package:di_cqur/domain/use_cases/control/send_disarm_command_use_case.dart';
import 'package:di_cqur/domain/use_cases/panel_user/get_panel_users_use_case.dart';
import 'package:di_cqur/domain/use_cases/panel_user/save_panel_user_use_case.dart';
import 'package:di_cqur/domain/use_cases/settings/get_audit_logs_use_case.dart';
import 'package:di_cqur/domain/use_cases/settings/get_command_logs_use_case.dart';
import 'package:di_cqur/domain/use_cases/settings/get_sim_details_use_case.dart';
import 'package:di_cqur/domain/use_cases/settings/manage_app_settings_use_case.dart';
import 'package:di_cqur/domain/use_cases/site/add_site_use_case.dart';
// Use Cases
import 'package:di_cqur/domain/use_cases/site/get_sites_use_case.dart';
import 'package:di_cqur/domain/use_cases/site/toggle_device_status_use_case.dart';
import 'package:di_cqur/domain/use_cases/user/get_user_use_case.dart';
import 'package:di_cqur/domain/use_cases/user/save_user_use_case.dart';
import 'package:di_cqur/domain/use_cases/zone/get_zones_use_case.dart';
import 'package:di_cqur/domain/use_cases/zone/update_zone_use_case.dart';
import 'package:di_cqur/screens/alarms/cubits/alarm_cubit.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository.dart';
import 'package:di_cqur/screens/alarms/repositories/alarm_repository_impl.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/audit_logs/cubits/audit_log_cubit.dart';
import 'package:di_cqur/screens/auth/biometric_auth/biometric_auth_presentation.dart';
import 'package:di_cqur/screens/auth/cubits/permission_cubit.dart';
import 'package:di_cqur/screens/auth/cubits/user_cubit.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';
import 'package:di_cqur/screens/auth/repositories/user_repository_impl.dart';
import 'package:di_cqur/screens/change_passcode/cubit/change_passcode_cubit.dart';
import 'package:di_cqur/screens/command_logs/cubits/command_log_cubit.dart';
import 'package:di_cqur/screens/control/cubits/controls_cubit.dart';
import 'package:di_cqur/screens/control/repositories/control_repository_impl.dart';
import 'package:di_cqur/screens/devices/devices_presentation.dart';
import 'package:di_cqur/screens/health/health_presentation.dart';
import 'package:di_cqur/screens/audit_logs/repositories/audit_log_repository.dart';
import 'package:di_cqur/screens/command_logs/repositories/command_log_repository.dart';
import 'package:di_cqur/screens/panel_users/penal_user/cubits/panel_user_setting_cubit.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_code_window_repo.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_user_repository.dart';
import 'package:di_cqur/screens/panel_users/repositories/panel_user_repository_impl.dart';
import 'package:di_cqur/screens/settings/cubits/sim_detail_cubit.dart';
import 'package:di_cqur/screens/settings/cubits/theme_cubit.dart';
import 'package:di_cqur/screens/settings/repositories/app_setting_repository_impl.dart';
import 'package:di_cqur/screens/settings/repositories/setting_table_repo.dart';
import 'package:di_cqur/screens/settings/repositories/sim_detail_repository_impl.dart';
import 'package:di_cqur/screens/settings/repositories/sim_details_repo.dart';
import 'package:di_cqur/screens/site_settings/site_settings_presentation.dart';
import 'package:di_cqur/screens/timing_and_protection/cubits/sync_time_cubit.dart';
import 'package:di_cqur/screens/zones/cubits/zone_label_cubit.dart';
import 'package:di_cqur/screens/zones/repositories/zone_label_repo.dart';
import 'package:di_cqur/screens/zones/repositories/zone_repository_impl.dart';
import 'package:get_it/get_it.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // 1. External & Platform
  await AppPreferences.init();
  await AppConfig.init();
  await AppDatabase.instance.database;
  await LoadDB.database;

  // 2. DataSources
  sl.registerLazySingleton<SiteLocalDataSource>(
    () => SiteLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<AlarmLocalDataSource>(
    () => AlarmLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<ControlLocalDataSource>(
    () => ControlLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<UserLocalDataSource>(
    () => UserLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<ZoneLocalDataSource>(
    () => ZoneLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<PanelUserLocalDataSource>(
    () => PanelUserLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<SmsTelephonyDataSource>(
    () => SmsTelephonyDataSourceImpl(),
  );

  // 3. Domain Repositories (Mapped to Implementations)
  sl.registerLazySingleton<ISiteRepository>(
    () => SiteRepositoryImpl(sl<SiteLocalDataSource>()),
  );
  sl.registerLazySingleton<domain_alarm.IAlarmRepository>(
    () => AlarmRepositoryImpl(sl<AlarmLocalDataSource>()),
  );
  sl.registerLazySingleton<IControlRepository>(
    () => ControlRepositoryImpl(
      localDataSource: sl<ControlLocalDataSource>(),
      telephonyDataSource: sl<SmsTelephonyDataSource>(),
    ),
  );
  sl.registerLazySingleton<domain_user.IUserRepository>(
    () => UserRepositoryImpl(sl<UserLocalDataSource>()),
  );
  sl.registerLazySingleton<IZoneRepository>(
    () => ZoneRepositoryImpl(sl<ZoneLocalDataSource>()),
  );
  sl.registerLazySingleton<domain_panel.IPanelUserRepository>(
    () => PanelUserRepositoryImpl(sl<PanelUserLocalDataSource>()),
  );
  sl.registerLazySingleton<IAuditLogRepository>(
    () => AuditLogRepositoryImpl(sl<AuditLogRepository>()),
  );
  sl.registerLazySingleton<ICommandLogRepository>(
    () => CommandLogRepositoryImpl(sl<CommandLogRepository>()),
  );
  sl.registerLazySingleton<ISimDetailRepository>(
    () => SimDetailRepositoryImpl(sl<SimDetailRepository>()),
  );
  sl.registerLazySingleton<IAppSettingRepository>(
    () => AppSettingRepositoryImpl(sl<SettingsRepository>()),
  );

  // 4. UseCases
  sl.registerLazySingleton<GetSitesUseCase>(
    () => GetSitesUseCase(sl<ISiteRepository>()),
  );
  sl.registerLazySingleton<AddSiteUseCase>(
    () => AddSiteUseCase(sl<ISiteRepository>()),
  );
  sl.registerLazySingleton<ToggleDeviceStatusUseCase>(
    () => ToggleDeviceStatusUseCase(sl<ISiteRepository>()),
  );

  sl.registerLazySingleton<GetAlarmsUseCase>(
    () => GetAlarmsUseCase(sl<domain_alarm.IAlarmRepository>()),
  );
  sl.registerLazySingleton<AcknowledgeAlarmUseCase>(
    () => AcknowledgeAlarmUseCase(sl<domain_alarm.IAlarmRepository>()),
  );

  sl.registerLazySingleton<SendArmCommandUseCase>(
    () => SendArmCommandUseCase(sl<IControlRepository>()),
  );
  sl.registerLazySingleton<SendDisarmCommandUseCase>(
    () => SendDisarmCommandUseCase(sl<IControlRepository>()),
  );
  sl.registerLazySingleton<GetDeviceStatusUseCase>(
    () => GetDeviceStatusUseCase(sl<IControlRepository>()),
  );

  sl.registerLazySingleton<GetUserUseCase>(
    () => GetUserUseCase(sl<domain_user.IUserRepository>()),
  );
  sl.registerLazySingleton<SaveUserUseCase>(
    () => SaveUserUseCase(sl<domain_user.IUserRepository>()),
  );
  sl.registerLazySingleton<VerifyPasscodeUseCase>(
    () => VerifyPasscodeUseCase(sl<domain_user.IUserRepository>()),
  );

  sl.registerLazySingleton<GetZonesUseCase>(
    () => GetZonesUseCase(sl<IZoneRepository>()),
  );
  sl.registerLazySingleton<UpdateZoneUseCase>(
    () => UpdateZoneUseCase(sl<IZoneRepository>()),
  );

  sl.registerLazySingleton<GetPanelUsersUseCase>(
    () => GetPanelUsersUseCase(sl<domain_panel.IPanelUserRepository>()),
  );
  sl.registerLazySingleton<SavePanelUserUseCase>(
    () => SavePanelUserUseCase(sl<domain_panel.IPanelUserRepository>()),
  );

  sl.registerLazySingleton<GetAuditLogsUseCase>(
    () => GetAuditLogsUseCase(sl<IAuditLogRepository>()),
  );
  sl.registerLazySingleton<GetCommandLogsUseCase>(
    () => GetCommandLogsUseCase(sl<ICommandLogRepository>()),
  );
  sl.registerLazySingleton<GetSimDetailsUseCase>(
    () => GetSimDetailsUseCase(sl<ISimDetailRepository>()),
  );
  sl.registerLazySingleton<ManageAppSettingsUseCase>(
    () => ManageAppSettingsUseCase(sl<IAppSettingRepository>()),
  );

  // 5. Legacy Repositories (Maintained for Backward Compatibility)
  sl.registerLazySingleton<UserRepository>(() => UserRepository());
  sl.registerLazySingleton<SiteRepository>(() => SiteRepository());
  sl.registerLazySingleton<DeviceStatusRepository>(
    () => DeviceStatusRepository(),
  );
  sl.registerLazySingleton<AlarmRepository>(() => AlarmRepository());
  sl.registerLazySingleton<CommandLogRepository>(() => CommandLogRepository());
  sl.registerLazySingleton<AuditLogRepository>(() => AuditLogRepository());
  sl.registerLazySingleton<SimDetailRepository>(() => SimDetailRepository());
  sl.registerLazySingleton<SettingsRepository>(() => SettingsRepository());
  sl.registerLazySingleton<PanelUserRepository>(() => PanelUserRepository());
  sl.registerLazySingleton<PanelCodeWindowRepository>(
    () => PanelCodeWindowRepository(),
  );
  sl.registerLazySingleton<ZoneService>(() => ZoneService());
  sl.registerLazySingleton<DeviceControl>(
    () => DeviceControl(statusRepo: sl<DeviceStatusRepository>()),
  );
  sl.registerLazySingleton<StatusSaveHelper>(
    () => StatusSaveHelper(
      repo: sl<DeviceStatusRepository>(),
      siteRepo: sl<SiteRepository>(),
      zoneService: sl<ZoneService>(),
      deviceControl: sl<DeviceControl>(),
    ),
  );
  sl.registerLazySingleton<AlarmControl>(
    () => AlarmControl(
      siteRepo: sl<SiteRepository>(),
      zoneService: sl<ZoneService>(),
      deviceControl: sl<DeviceControl>(),
      statusSaveHelper: sl<StatusSaveHelper>(),
    ),
  );

  // 6. Cubits
  sl.registerLazySingleton<CommandLogCubit>(() => CommandLogCubit());
  sl.registerLazySingleton<AlarmDevicesCubit>(() => AlarmDevicesCubit());
  sl.registerLazySingleton<AuditLogCubit>(() => AuditLogCubit());
  sl.registerLazySingleton<ThemeCubit>(() => ThemeCubit());
  sl.registerLazySingleton<PermissionCubit>(() => PermissionCubit());
  sl.registerLazySingleton<AlarmCubit>(() => AlarmCubit());
  sl.registerLazySingleton<DeviceStatusCubit>(() => DeviceStatusCubit());
  sl.registerLazySingleton<HealthDashboardCubit>(() => HealthDashboardCubit());
  sl.registerFactory<HealthDetailsCubit>(() => HealthDetailsCubit());
  sl.registerLazySingleton<DevicesDashboardCubit>(
    () => DevicesDashboardCubit(),
  );
  sl.registerFactory<AddDeviceCubit>(() => AddDeviceCubit());
  sl.registerFactory<DeviceSettingsCubit>(() => DeviceSettingsCubit());
  sl.registerFactory<DisabledDevicesCubit>(() => DisabledDevicesCubit());
  sl.registerLazySingleton<SimDetailCubit>(() => SimDetailCubit());
  sl.registerLazySingleton<ZoneCubit>(() => ZoneCubit());
  sl.registerLazySingleton<SyncTimeCubit>(() => SyncTimeCubit());
  sl.registerLazySingleton<UserCubit>(() => UserCubit(sl<UserRepository>()));
  sl.registerFactory<ChangePasscodeCubit>(() => ChangePasscodeCubit());
  sl.registerFactory<SiteSettingsCubit>(() => SiteSettingsCubit());
  sl.registerFactory<BiometricAuthCubit>(() => BiometricAuthCubit());

  // SendCommandService — reusable SMS sender for the whole app
  sl.registerLazySingleton<SendCommandService>(
    () => SendCommandService(
      siteRepository: sl<SiteRepository>(),
      simDetailRepository: sl<SimDetailRepository>(),
      commandLogCubit: sl<CommandLogCubit>(),
    ),
  );

  // Command Engine Data Source, Repo, UseCases & Dispatcher
  sl.registerLazySingleton<CommandLocalDataSource>(
    () => CommandLocalDataSource(),
  );
  sl.registerLazySingleton<ICommandRepository>(
    () => CommandRepositoryImpl(sl<CommandLocalDataSource>()),
  );
  sl.registerLazySingleton<EnqueueCommandUseCase>(
    () => EnqueueCommandUseCase(sl<ICommandRepository>()),
  );
  sl.registerLazySingleton<WatchCommandUseCase>(
    () => WatchCommandUseCase(sl<ICommandRepository>()),
  );
  sl.registerLazySingleton<CancelPanelCommandsUseCase>(
    () => CancelPanelCommandsUseCase(sl<ICommandRepository>()),
  );

  sl.registerLazySingleton<CommandDispatcher>(
    () => CommandDispatcher(
      repository: sl<ICommandRepository>(),
      enqueueCommandUseCase: sl<EnqueueCommandUseCase>(),
      watchCommandUseCase: sl<WatchCommandUseCase>(),
      sendCommandService: sl<SendCommandService>(),
    )..initialize(),
  );

  sl.registerLazySingleton<CommandCubit>(
    () => CommandCubit(
      dispatcher: sl<CommandDispatcher>(),
      enqueueCommandUseCase: sl<EnqueueCommandUseCase>(),
      commandRepository: sl<ICommandRepository>(),
    ),
  );

  // PanelCommandService — named command methods used across all screens
  sl.registerLazySingleton<PanelCommandService>(
    () => PanelCommandService(
      commandService: sl<SendCommandService>(),
      dispatcher: sl<CommandDispatcher>(),
    ),
  );

  sl.registerLazySingleton<ControlCubit>(
    () => ControlCubit(
      sl<CommandLogCubit>(),
      userRepository: sl<UserRepository>(),
      repository: sl<SiteRepository>(),
      simDetailRepository: sl<SimDetailRepository>(),
      repo: sl<DeviceStatusRepository>(),
    ),
  );

  sl.registerLazySingleton<PanelUserCubit>(
    () => PanelUserCubit(
      sl<CommandLogCubit>(),
      repository: sl<PanelUserRepository>(),
      userRepository: sl<UserRepository>(),
      siteRepository: sl<SiteRepository>(),
      simDetailRepository: sl<SimDetailRepository>(),
      windowRepository: sl<PanelCodeWindowRepository>(),
    ),
  );
}
