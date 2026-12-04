import 'package:di_cqur/core/constants/app_navigation_key.dart';
import 'package:di_cqur/core/router/app_page_transition.dart';
import 'package:di_cqur/core/router/route_names.dart';
import 'package:di_cqur/core/services/alert_notification_service.dart';
import 'package:di_cqur/core/utils/app_confirmation_popup.dart';
import 'package:di_cqur/core/widgets/custom_bottom_navigation_bar.dart';
import 'package:di_cqur/data/models/screen_args.dart';
import 'package:di_cqur/screens/alarms/alarms_screen.dart';
import 'package:di_cqur/screens/alarms_devices/alarms_devices_screen.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/audit_logs/screens/audit_logs_screen.dart';
import 'package:di_cqur/screens/auth/passcode/passcode_screen.dart';
import 'package:di_cqur/screens/auth/screens/auth_gateway.dart';
import 'package:di_cqur/screens/auth/screens/biometric_authentication.dart';
import 'package:di_cqur/screens/auth/screens/splash.dart';
import 'package:di_cqur/screens/auth/screens/user_register_update.dart';
import 'package:di_cqur/screens/change_passcode/change_passcode.dart';
import 'package:di_cqur/screens/command_logs/screens/command_log_screen.dart';
import 'package:di_cqur/screens/control/control_screen.dart';
import 'package:di_cqur/screens/devices/add_device/add_device_form.dart';
import 'package:di_cqur/screens/devices/device_settings/screens/device_for_settings.dart';
import 'package:di_cqur/screens/devices/devices_dashboard/devices_screen.dart';
import 'package:di_cqur/screens/devices/disabled_devices/screens/disabled_device.dart';
import 'package:di_cqur/screens/dial_retry/dial_count_setting.dart';
import 'package:di_cqur/screens/health/screens/health.dart';
import 'package:di_cqur/screens/panel_users/panel_user_list/show_panel_user_list.dart';
import 'package:di_cqur/screens/panel_users/penal_user/penal_user_screen.dart';
import 'package:di_cqur/screens/settings/screens/settings.dart';
import 'package:di_cqur/screens/site_settings/screens/site_settings_details.dart';
import 'package:di_cqur/screens/site_settings/screens/switch_control_page.dart';
import 'package:di_cqur/screens/sync_time/sync_time_screen.dart';
import 'package:di_cqur/screens/timing_and_protection/screens/change_protection_mode.dart';
import 'package:di_cqur/screens/timing_and_protection/screens/set_alarm_time.dart';
import 'package:di_cqur/screens/timing_and_protection/screens/set_delay_time.dart';
import 'package:di_cqur/screens/zones/screens/zone_setting_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

final GlobalKey<NavigatorState> _shellNavigatorDevices =
    GlobalKey<NavigatorState>(debugLabel: 'shellDevices');
final GlobalKey<NavigatorState> _shellNavigatorAlarms =
    GlobalKey<NavigatorState>(debugLabel: 'shellAlarms');
final GlobalKey<NavigatorState> _shellNavigatorHealth =
    GlobalKey<NavigatorState>(debugLabel: 'shellHealth');
final GlobalKey<NavigatorState> _shellNavigatorSettings =
    GlobalKey<NavigatorState>(debugLabel: 'shellSettings');

final GoRouter appRouter = GoRouter(
  navigatorKey: navigatorKey,
  initialLocation: AppRoutePaths.splash,
  debugLogDiagnostics: false,
  routes: [
    GoRoute(
      path: AppRoutePaths.splash,
      name: AppRouteNames.splash,
      pageBuilder: (context, state) => buildAppTransitionPage(
        context: context,
        state: state,
        child: const SplashScreen(),
      ),
    ),
    GoRoute(
      path: AppRoutePaths.passcode,
      name: AppRouteNames.passcode,
      pageBuilder: (context, state) {
        final args = ScreenArgs.fromExtra(state.extra);
        return buildAppTransitionPage(
          context: context,
          state: state,
          child: PasscodeScreen(
            storedPasscode: args.panelPin,
            onSuccess: () {
              isAppAuthenticated = true;
              final isAlarmLaunch = coldStartAlertPayload != null;
              final isHealthLaunch = coldStartStatusPayload != null;
              final isZoneFaultLaunch = coldStartZoneFaultPayload != null;

              final String targetPath = isAlarmLaunch
                  ? AppRoutePaths.alarms
                  : AppRoutePaths.devices;

              final Map? savedStatusMap = coldStartStatusPayload;
              final Map? savedFaultMap = coldStartZoneFaultPayload;
              coldStartAlertPayload = null;
              coldStartStatusPayload = null;
              coldStartZoneFaultPayload = null;

              if (args.onSuccess != null) {
                args.onSuccess!();
              }

              if (context.mounted) {
                context.go(targetPath);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  try {
                    final ctx = navigatorKey.currentContext;
                    if (ctx != null && ctx.mounted) {
                      if (isAlarmLaunch) {
                        ctx.read<AlarmDevicesCubit>().loadSiteSummaries(
                          forceLoading: true,
                        );
                      } else if (isHealthLaunch) {
                        final sender =
                            savedStatusMap?['sender']?.toString() ?? '';
                        final siteName =
                            savedStatusMap?['siteName']?.toString() ?? '';
                        AlertNotificationService.pushHealthDetailsForPanel(
                          ctx,
                          sender,
                          siteName,
                        );
                      } else if (isZoneFaultLaunch) {
                        AlertNotificationService.navigateToZoneFaultControl(
                          savedFaultMap,
                        );
                      }
                    }
                  } catch (_) {}
                });
              }
            },
          ),
        );
      },
    ),
    GoRoute(
      path: AppRoutePaths.authGateway,
      name: AppRouteNames.authGateway,
      pageBuilder: (context, state) {
        final args = ScreenArgs.fromExtra(state.extra);
        return buildAppTransitionPage(
          context: context,
          state: state,
          child: AuthGatewayScreen(
            args: args,
            onAuthSuccess: () {
              isAppAuthenticated = true;
              final isAlarmLaunch = coldStartAlertPayload != null;
              final isHealthLaunch = coldStartStatusPayload != null;
              final isZoneFaultLaunch = coldStartZoneFaultPayload != null;

              final String targetPath = isAlarmLaunch
                  ? AppRoutePaths.alarms
                  : AppRoutePaths.devices;

              final Map? savedStatusMap = coldStartStatusPayload;
              final Map? savedFaultMap = coldStartZoneFaultPayload;
              coldStartAlertPayload = null;
              coldStartStatusPayload = null;
              coldStartZoneFaultPayload = null;

              if (args.onAuthSuccess != null) {
                args.onAuthSuccess!();
              }

              if (context.mounted) {
                context.go(targetPath);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  try {
                    final ctx = navigatorKey.currentContext;
                    if (ctx != null && ctx.mounted) {
                      if (isAlarmLaunch) {
                        ctx.read<AlarmDevicesCubit>().loadSiteSummaries(
                          forceLoading: true,
                        );
                      } else if (isHealthLaunch) {
                        final sender =
                            savedStatusMap?['sender']?.toString() ?? '';
                        final siteName =
                            savedStatusMap?['siteName']?.toString() ?? '';
                        AlertNotificationService.pushHealthDetailsForPanel(
                          ctx,
                          sender,
                          siteName,
                        );
                      } else if (isZoneFaultLaunch) {
                        AlertNotificationService.navigateToZoneFaultControl(
                          savedFaultMap,
                        );
                      }
                    }
                  } catch (_) {}
                });
              }
            },
          ),
        );
      },
    ),

    GoRoute(
      path: AppRoutePaths.biometricAuth,
      name: AppRouteNames.biometricAuth,
      pageBuilder: (context, state) {
        final args = ScreenArgs.fromExtra(state.extra);
        return buildAppTransitionPage(
          context: context,
          state: state,
          child: Scaffold(
            body: Center(
              child: BiometricAuthCard(
                onSuccess: () {
                  isAppAuthenticated = true;
                  final isAlarmLaunch = coldStartAlertPayload != null;
                  final isHealthLaunch = coldStartStatusPayload != null;
                  final isZoneFaultLaunch = coldStartZoneFaultPayload != null;

                  final String targetPath = isAlarmLaunch
                      ? AppRoutePaths.alarms
                      : AppRoutePaths.devices;

                  final Map? savedStatusMap = coldStartStatusPayload;
                  final Map? savedFaultMap = coldStartZoneFaultPayload;
                  coldStartAlertPayload = null;
                  coldStartStatusPayload = null;
                  coldStartZoneFaultPayload = null;

                  if (args.onSuccess != null) {
                    args.onSuccess!();
                  }

                  if (context.mounted) {
                    context.go(targetPath);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      try {
                            final ctx = navigatorKey.currentContext;
                        if (ctx != null && ctx.mounted) {
                          if (isAlarmLaunch) {
                            ctx.read<AlarmDevicesCubit>().loadSiteSummaries(
                              forceLoading: true,
                            );
                          } else if (isHealthLaunch) {
                            final sender =
                                savedStatusMap?['sender']?.toString() ?? '';
                            final siteName =
                                savedStatusMap?['siteName']?.toString() ?? '';
                            AlertNotificationService.pushHealthDetailsForPanel(
                              ctx,
                              sender,
                              siteName,
                            );
                          } else if (isZoneFaultLaunch) {
                            AlertNotificationService.navigateToZoneFaultControl(
                              savedFaultMap,
                            );
                          }
                        }
                      } catch (_) {}
                    });
                  }
                },
              ),
            ),
          ),
        );
      },
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;

            if (navigationShell.currentIndex != 0) {
              navigationShell.goBranch(0);
              return;
            }

            final shouldExit = await showAppConfirmationDialog(
              context: context,
              title: 'Exit App',
              message: 'Are you sure you want to close the application?',
              okText: 'Exit',
              cancelText: 'Cancel',
              icon: Icons.exit_to_app_rounded,
              primaryColor: Theme.of(context).colorScheme.error,
            );

            if (shouldExit == true) {
              SystemNavigator.pop();
            }
          },
          child: Scaffold(
            body: Stack(
              children: [
                navigationShell,
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: CustomBottomNavigationBar(
                    selectedIndex: navigationShell.currentIndex,
                    onItemTapped: (index) {
                      navigationShell.goBranch(
                        index,
                        initialLocation: index == navigationShell.currentIndex,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
      branches: [
        StatefulShellBranch(
          navigatorKey: _shellNavigatorDevices,
          routes: [
            GoRoute(
              path: AppRoutePaths.devices,
              name: AppRouteNames.devices,
              pageBuilder: (context, state) => buildAppTransitionPage(
                context: context,
                state: state,
                child: const DevicesScreen(),
              ),
              routes: [
                GoRoute(
                  path: AppRoutePaths.addDevice,
                  name: AppRouteNames.addDevice,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: AddDeviceForm(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.control,
                  name: AppRouteNames.control,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: ControlScreen(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.siteSettings,
                  name: AppRouteNames.siteSettings,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: SiteSettingsDetails(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.panelUsers,
                  name: AppRouteNames.panelUsers,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: ShowPanelUserList(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.penalUser,
                  name: AppRouteNames.penalUser,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: PenalUserScreen(
                        panelId: args.panelId ?? 0,
                        simNumber: args.effectiveSimNumber,
                      ),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.zoneSettings,
                  name: AppRouteNames.zoneSettings,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: ZoneSettingsMenu(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.dialSettings,
                  name: AppRouteNames.dialSettings,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: DialSettingsPage(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.protectionMode,
                  name: AppRouteNames.protectionMode,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: ProtectionModePage(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.changePasscode,
                  name: AppRouteNames.changePasscode,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: ChangePasscodePage(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.switchControl,
                  name: AppRouteNames.switchControl,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: AutoSwitchControlPage(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.alarmTime,
                  name: AppRouteNames.alarmTime,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: SetAlarmTimePage(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.delayTime,
                  name: AppRouteNames.delayTime,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: SetDelayPage(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.commandLogs,
                  name: AppRouteNames.commandLogs,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: CommandLogScreen(args: args),
                    );
                  },
                ),
              ],
            ),
          ],
        ),

        StatefulShellBranch(
          navigatorKey: _shellNavigatorAlarms,
          routes: [
            GoRoute(
              path: AppRoutePaths.alarms,
              name: AppRouteNames.alarms,
              pageBuilder: (context, state) => buildAppTransitionPage(
                context: context,
                state: state,
                child: const AlarmsScreen(),
              ),
            ),
          ],
        ),

        StatefulShellBranch(
          navigatorKey: _shellNavigatorHealth,
          routes: [
            GoRoute(
              path: AppRoutePaths.health,
              name: AppRouteNames.health,
              pageBuilder: (context, state) => buildAppTransitionPage(
                context: context,
                state: state,
                child: const HealthScreen(),
              ),
            ),
          ],
        ),

        StatefulShellBranch(
          navigatorKey: _shellNavigatorSettings,
          routes: [
            GoRoute(
              path: AppRoutePaths.settings,
              name: AppRouteNames.settings,
              pageBuilder: (context, state) => buildAppTransitionPage(
                context: context,
                state: state,
                child: const Settings(),
              ),
              routes: [
                GoRoute(
                  path: AppRoutePaths.auditLogs,
                  name: AppRouteNames.auditLogs,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) => buildAppTransitionPage(
                    context: context,
                    state: state,
                    child: const AuditLogsPage(),
                  ),
                ),
                GoRoute(
                  path: AppRoutePaths.syncTime,
                  name: AppRouteNames.syncTime,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: SyncTimeScreen(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.deviceSettings,
                  name: AppRouteNames.deviceSettings,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) => buildAppTransitionPage(
                    context: context,
                    state: state,
                    child: const DeviceSettings(),
                  ),
                ),
                GoRoute(
                  path: AppRoutePaths.disabledDevices,
                  name: AppRouteNames.disabledDevices,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) => buildAppTransitionPage(
                    context: context,
                    state: state,
                    child: const DisabledDevices(),
                  ),
                ),
                GoRoute(
                  path: AppRoutePaths.userForm,
                  name: AppRouteNames.userForm,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: UserFormPage(args: args),
                    );
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.siteAlarmsDetail,
                  name: AppRouteNames.siteAlarmsDetail,
                  parentNavigatorKey: navigatorKey,
                  pageBuilder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return buildAppTransitionPage(
                      context: context,
                      state: state,
                      child: AlarmDevicesScreen(args: args),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
