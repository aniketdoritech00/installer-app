import 'package:di_cqur/core/constants/app_navigation_key.dart';
import 'package:di_cqur/core/router/route_names.dart';
import 'package:di_cqur/core/utils/app_confirmation_popup.dart';
import 'package:di_cqur/core/widgets/custome_bottom_navigation_bar.dart';
import 'package:di_cqur/data/models/screen_args.dart';
import 'package:di_cqur/screens/alarms/screens/alarms_screen.dart';
import 'package:di_cqur/screens/alarms_devices/alarms_devices_screen.dart';
import 'package:di_cqur/screens/audit_logs/screens/audit_logs_screen.dart';
import 'package:di_cqur/screens/auth/screens/auth_gateway.dart';
import 'package:di_cqur/screens/auth/screens/biometric_authentication.dart';
import 'package:di_cqur/screens/auth/screens/passcode_screen.dart';
import 'package:di_cqur/screens/auth/screens/splash.dart';
import 'package:di_cqur/screens/auth/screens/user_register_update.dart';
import 'package:di_cqur/screens/change_passcode/change_passcode.dart';
import 'package:di_cqur/screens/command_logs/screens/command_log_screen.dart';
import 'package:di_cqur/screens/control/screens/control_screen.dart';
import 'package:di_cqur/screens/devices/add_device/add_device_form.dart';
import 'package:di_cqur/screens/devices/device_settings/screens/device_for_settings.dart';
import 'package:di_cqur/screens/devices/devices_dashboard/devices_screen.dart';
import 'package:di_cqur/screens/devices/disabled_devices/screens/disabled_device.dart';
import 'package:di_cqur/screens/dial_retry/dial_count_setting.dart';
import 'package:di_cqur/screens/health/screens/health.dart';
import 'package:di_cqur/screens/panel_users/screens/show_panel_user_list.dart';
import 'package:di_cqur/screens/settings/screens/settings.dart';
import 'package:di_cqur/screens/site_settings/screens/site_settings_details.dart';
import 'package:di_cqur/screens/site_settings/screens/switch_control_page.dart';
import 'package:di_cqur/screens/timing_and_protection/screens/change_protection_mode.dart';
import 'package:di_cqur/screens/timing_and_protection/screens/set_alarm_time.dart';
import 'package:di_cqur/screens/timing_and_protection/screens/set_delay_time.dart';
import 'package:di_cqur/screens/timing_and_protection/screens/sync_time_screen.dart';
import 'package:di_cqur/screens/zones/screens/zone_setting_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    // 1. Splash Screen
    GoRoute(
      path: AppRoutePaths.splash,
      name: AppRouteNames.splash,
      builder: (context, state) => const SplashScreen(),
    ),

    // 2. Passcode Screen
    GoRoute(
      path: AppRoutePaths.passcode,
      name: AppRouteNames.passcode,
      builder: (context, state) {
        final args = ScreenArgs.fromExtra(state.extra);
        return PasscodeScreen(args: args);
      },
    ),

    // 3. Auth Gateway Modal
    GoRoute(
      path: AppRoutePaths.authGateway,
      name: AppRouteNames.authGateway,
      builder: (context, state) {
        final args = ScreenArgs.fromExtra(state.extra);
        return AuthGatewayScreen(args: args);
      },
    ),

    // 4. Biometric Auth Setup
    GoRoute(
      path: AppRoutePaths.biometricAuth,
      name: AppRouteNames.biometricAuth,
      builder: (context, state) {
        final args = ScreenArgs.fromExtra(state.extra);
        return Scaffold(
          body: Center(
            child: BiometricAuthCard(
              onSuccess: args.onSuccess ?? () => context.pop(),
            ),
          ),
        );
      },
    ),

    // 5. Stateful Bottom Navigation Shell (Tabs 0 to 3)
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
        // Tab 0: Devices
        StatefulShellBranch(
          navigatorKey: _shellNavigatorDevices,
          routes: [
            GoRoute(
              path: AppRoutePaths.devices,
              name: AppRouteNames.devices,
              builder: (context, state) => const DevicesScreen(),
              routes: [
                GoRoute(
                  path: AppRoutePaths.addDevice,
                  name: AppRouteNames.addDevice,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return AddDeviceForm(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.control,
                  name: AppRouteNames.control,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return ControlScreen(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.siteSettings,
                  name: AppRouteNames.siteSettings,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return SiteSettingsDetails(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.panelUsers,
                  name: AppRouteNames.panelUsers,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return ShowPanelUserList(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.zoneSettings,
                  name: AppRouteNames.zoneSettings,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return ZoneSettingsMenu(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.dialSettings,
                  name: AppRouteNames.dialSettings,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return DialSettingsPage(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.protectionMode,
                  name: AppRouteNames.protectionMode,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return ProtectionModePage(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.changePasscode,
                  name: AppRouteNames.changePasscode,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return ChangePasscodePage(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.switchControl,
                  name: AppRouteNames.switchControl,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return AutoSwitchControlPage(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.alarmTime,
                  name: AppRouteNames.alarmTime,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return SetAlarmTimePage(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.delayTime,
                  name: AppRouteNames.delayTime,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return SetDelayPage(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.commandLogs,
                  name: AppRouteNames.commandLogs,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return CommandLogScreen(args: args);
                  },
                ),
              ],
            ),
          ],
        ),

        // Tab 1: Alarms
        StatefulShellBranch(
          navigatorKey: _shellNavigatorAlarms,
          routes: [
            GoRoute(
              path: AppRoutePaths.alarms,
              name: AppRouteNames.alarms,
              builder: (context, state) => const AlarmsScreen(),
            ),
          ],
        ),

        // Tab 2: Health
        StatefulShellBranch(
          navigatorKey: _shellNavigatorHealth,
          routes: [
            GoRoute(
              path: AppRoutePaths.health,
              name: AppRouteNames.health,
              builder: (context, state) => const HealthScreen(),
            ),
          ],
        ),

        // Tab 3: Settings
        StatefulShellBranch(
          navigatorKey: _shellNavigatorSettings,
          routes: [
            GoRoute(
              path: AppRoutePaths.settings,
              name: AppRouteNames.settings,
              builder: (context, state) => const Settings(),
              routes: [
                GoRoute(
                  path: AppRoutePaths.auditLogs,
                  name: AppRouteNames.auditLogs,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) => const AuditLogsPage(),
                ),
                GoRoute(
                  path: AppRoutePaths.syncTime,
                  name: AppRouteNames.syncTime,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return SyncTimeScreen(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.deviceSettings,
                  name: AppRouteNames.deviceSettings,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) => const DeviceSettings(),
                ),
                GoRoute(
                  path: AppRoutePaths.disabledDevices,
                  name: AppRouteNames.disabledDevices,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) => const DisabledDevices(),
                ),
                GoRoute(
                  path: AppRoutePaths.userForm,
                  name: AppRouteNames.userForm,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return UserFormPage(args: args);
                  },
                ),
                GoRoute(
                  path: AppRoutePaths.siteAlarmsDetail,
                  name: AppRouteNames.siteAlarmsDetail,
                  parentNavigatorKey: navigatorKey,
                  builder: (context, state) {
                    final args = ScreenArgs.fromExtra(state.extra);
                    return AlarmDevicesScreen(args: args);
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
