import 'package:di_cqur/core/router/app_router.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/data/models/create_site_model.dart';
import 'package:di_cqur/data/models/device_status_model.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';
import 'package:di_cqur/screens/auth/repositories/user_repo.dart';
import 'package:di_cqur/screens/devices/devices_presentation.dart';
import 'package:di_cqur/screens/health/cubits/device_status_cubit.dart';
import 'package:di_cqur/screens/health/repositories/device_status_log.dart';
import 'package:di_cqur/screens/health/screens/health_details.dart';

class AlertNotificationService {
  AlertNotificationService._();

  static final AlertNotificationService instance = AlertNotificationService._();

  static const MethodChannel _alertChannel = MethodChannel(
    'com.doritech.installer/alert',
  );
  static String? _lastHealthPanelKey;
  static DateTime? _lastHealthNavigationAt;
  static String? _lastZoneFaultPanelKey;
  static DateTime? _lastZoneFaultNavigationAt;

  static bool _claimHealthNavigation(String senderPhone, String siteName) {
    final panelKey =
        '${AppUtils.cleanPhoneNumber(senderPhone)}|${siteName.trim().toLowerCase()}';
    final now = DateTime.now();
    if (_lastHealthPanelKey == panelKey &&
        _lastHealthNavigationAt != null &&
        now.difference(_lastHealthNavigationAt!) < const Duration(seconds: 3)) {
      return false;
    }
    _lastHealthPanelKey = panelKey;
    _lastHealthNavigationAt = now;
    return true;
  }

  Future<void> init() async {
    _alertChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAlertReceived') {
        final payload = call.arguments?.toString();
        debugPrint(
          '🚨 [AlertNotificationService] onAlertReceived invoked natively: $payload',
        );
        _navigateToAlarmsScreen(payload: payload);
      } else if (call.method == 'onStatusReceived') {
        final map = call.arguments as Map?;
        debugPrint(
          '📊 [AlertNotificationService] onStatusReceived invoked natively: $map',
        );
        _navigateToHealthScreen(statusMap: map);
      } else if (call.method == 'onZoneFaultReceived') {
        _navigateToZoneFaultControl(call.arguments as Map?);
      }
    });

    try {
      final String? initialAlert = await _alertChannel.invokeMethod<String>(
        'getInitialAlert',
      );
      if (initialAlert != null && initialAlert.isNotEmpty) {
        debugPrint(
          '🚨 [AlertNotificationService] Cold start alert received: $initialAlert',
        );
        coldStartAlertPayload = initialAlert;
        _navigateToAlarmsScreen(payload: initialAlert);
      }
    } catch (e) {
      debugPrint('Error getting initial alert: $e');
    }

    try {
      final Map? initialStatus = await _alertChannel.invokeMethod<Map>(
        'getInitialStatus',
      );
      if (initialStatus != null && initialStatus.isNotEmpty) {
        debugPrint(
          '📊 [AlertNotificationService] Cold start status received: $initialStatus',
        );
        coldStartStatusPayload = initialStatus;
        _navigateToHealthScreen(statusMap: initialStatus);
      }
    } catch (e) {
      debugPrint('Error getting initial status: $e');
    }

    try {
      final Map? initialFault = await _alertChannel.invokeMethod<Map>(
        'getInitialZoneFault',
      );
      if (initialFault != null && initialFault.isNotEmpty) {
        coldStartZoneFaultPayload = initialFault;
        _navigateToZoneFaultControl(initialFault);
      }
    } catch (e) {
      debugPrint('Error getting initial zone fault: $e');
    }
  }

  void _navigateToHealthScreen({Map? statusMap}) {
    try {
      final context = navigatorKey.currentContext;
      if (context != null) {
        String location = '';
        try {
          location = GoRouterState.of(context).matchedLocation;
        } catch (_) {}

        final isAuthRoute =
            location == AppRoutePaths.splash ||
            location == AppRoutePaths.passcode ||
            location == AppRoutePaths.authGateway ||
            location == AppRoutePaths.biometricAuth;

        if (!isAppAuthenticated || isAuthRoute) {
          debugPrint(
            '📊 [AlertNotificationService] App NOT authenticated or on Auth screen, holding status payload...',
          );
          coldStartStatusPayload = statusMap ?? coldStartStatusPayload;
          return;
        }

        final senderPhone = statusMap?['sender']?.toString() ?? '';
        final siteName = statusMap?['siteName']?.toString() ?? '';
        if (!_claimHealthNavigation(senderPhone, siteName)) {
          debugPrint(
            '[AlertNotificationService] Ignoring duplicate status notification tap.',
          );
          return;
        }

        coldStartStatusPayload = null;

        // Base route is Devices screen so pressing Back on HealthDetails lands on Devices tab
        appRouter.go(AppRoutePaths.devices);

        WidgetsBinding.instance.addPostFrameCallback((_) async {
          try {
            final currentCtx = navigatorKey.currentContext;
            if (currentCtx != null && currentCtx.mounted) {
              await pushHealthDetailsForPanel(
                currentCtx,
                senderPhone,
                siteName,
                navigationAlreadyClaimed: true,
              );
            }
          } catch (e) {
            debugPrint('Error pushing HealthDetails: $e');
          }
        });

        debugPrint(
          '✅ [AlertNotificationService] Opened HealthDetails directly for $senderPhone ($siteName)! Back lands on Devices.',
        );
      } else {
        coldStartStatusPayload = statusMap ?? coldStartStatusPayload;
      }
    } catch (e) {
      debugPrint('❌ [AlertNotificationService] Health navigation error: $e');
      if (isAppAuthenticated) {
        try {
          appRouter.go(AppRoutePaths.devices);
        } catch (_) {}
      } else {
        coldStartStatusPayload = statusMap ?? coldStartStatusPayload;
      }
    }
  }

  static void navigateToZoneFaultControl(Map? faultMap) {
    instance._navigateToZoneFaultControl(faultMap);
  }

  void _navigateToZoneFaultControl(Map? faultMap) {
    final payload = faultMap;
    if (payload == null) return;

    final sender = payload['sender']?.toString() ?? '';
    final siteName = payload['siteName']?.toString() ?? '';
    final context = navigatorKey.currentContext;
    if (context == null) {
      coldStartZoneFaultPayload = payload;
      return;
    }

    var location = '';
    try {
      location = GoRouterState.of(context).matchedLocation;
    } catch (_) {}
    final isAuthRoute = location == AppRoutePaths.splash ||
        location == AppRoutePaths.passcode ||
        location == AppRoutePaths.authGateway ||
        location == AppRoutePaths.biometricAuth;
    if (!isAppAuthenticated || isAuthRoute) {
      coldStartZoneFaultPayload = payload;
      return;
    }

    final key = '${AppUtils.cleanPhoneNumber(sender)}|${siteName.toLowerCase()}';
    final now = DateTime.now();
    if (_lastZoneFaultPanelKey == key &&
        _lastZoneFaultNavigationAt != null &&
        now.difference(_lastZoneFaultNavigationAt!) < const Duration(seconds: 3)) {
      return;
    }
    _lastZoneFaultPanelKey = key;
    _lastZoneFaultNavigationAt = now;
    coldStartZoneFaultPayload = null;
    appRouter.go(AppRoutePaths.devices);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        var site = await SiteRepository().getByPhone(sender);
        if (site == null && siteName.trim().isNotEmpty) {
          final allSites = await SiteRepository().getAll();
          for (final candidate in allSites) {
            if (candidate.siteName.trim().toLowerCase() ==
                siteName.trim().toLowerCase()) {
              site = candidate;
              break;
            }
          }
        }
        if (site == null) return;
        AppSingleton.isFireGuard = AppUtils.isFireGuard(site.panelType);
        AppUtils.deviceType(site.panelType);
        appRouter.pushNamed(
          AppRouteNames.control,
          extra: ScreenArgs(site: site, phoneNo: sender),
        );
      } catch (error) {
        debugPrint('[AlertNotificationService] Control navigation failed: $error');
      }
    });
  }

  static Future<void> pushHealthDetailsForPanel(
    BuildContext context,
    String senderPhone,
    String siteName, {
    bool navigationAlreadyClaimed = false,
  }) async {
    if (!navigationAlreadyClaimed &&
        !_claimHealthNavigation(senderPhone, siteName)) {
      debugPrint(
        '[AlertNotificationService] Ignoring duplicate HealthDetails push.',
      );
      return;
    }
    try {
      final cleanPhone = AppUtils.cleanPhoneNumber(senderPhone);
      final siteCubit = context.read<DevicesDashboardCubit>();
      final statusCubit = context.read<DeviceStatusCubit>();

      List<SiteMasterModel> sites = [];
      if (siteCubit.state is DevicesDashboardLoaded) {
        sites = (siteCubit.state as DevicesDashboardLoaded).sites;
      } else {
        final siteRepo = SiteRepository();
        sites = await siteRepo.getAll();
      }

      SiteMasterModel? matchedSite;
      for (var s in sites) {
        final sPhone = AppUtils.cleanPhoneNumber(s.simNumber);
        if ((cleanPhone.isNotEmpty && sPhone == cleanPhone) ||
            (siteName.isNotEmpty &&
                s.siteName.toLowerCase() == siteName.toLowerCase())) {
          matchedSite = s;
          break;
        }
      }

      if (matchedSite == null && sites.isNotEmpty) {
        matchedSite = sites.first;
      }

      if (matchedSite == null) return;

      List<DeviceStatus> statuses = statusCubit.list;
      if (statuses.isEmpty) {
        final deviceRepo = DeviceStatusRepository();
        statuses = await deviceRepo.getAll();
      }

      DeviceStatus matchedDevice = DeviceStatus.empty();
      final targetSim = AppUtils.cleanPhoneNumber(matchedSite.simNumber);
      for (var d in statuses) {
        if (AppUtils.cleanPhoneNumber(d.phoneNo) == targetSim) {
          matchedDevice = d;
          break;
        }
      }

      final userRepository = UserRepository();
      final user = await userRepository.getFirstUser();
      final userId = user?.id ?? 0;
      AppSingleton.isFireGuard = AppUtils.isFireGuard(matchedSite.panelType);
      AppUtils.deviceType(matchedSite.panelType);

      if (context.mounted) {
        context.pushScreen(
          HealthDetails(
            device: matchedDevice,
            noOfZones: matchedSite.numberOfZone,
            siteName: matchedSite.siteName,
            phoneNo: matchedSite.simNumber,
            userId: userId,
            panelType: matchedSite.panelType,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error pushing HealthDetails: $e');
    }
  }

  void _navigateToAlarmsScreen({String? payload}) {
    try {
      final context = navigatorKey.currentContext;
      if (context != null) {
        String location = '';
        try {
          location = GoRouterState.of(context).matchedLocation;
        } catch (_) {}

        final isAuthRoute =
            location == AppRoutePaths.splash ||
            location == AppRoutePaths.passcode ||
            location == AppRoutePaths.authGateway ||
            location == AppRoutePaths.biometricAuth;

        // CRITICAL SECURITY ENFORCEMENT:
        // If app is not authenticated OR currently on any auth screen, HOLD payload for post-auth navigation.
        if (!isAppAuthenticated || isAuthRoute) {
          debugPrint(
            '🚨 [AlertNotificationService] App NOT authenticated or on Auth screen (authenticated=$isAppAuthenticated, route=$location), holding payload for post-auth navigation...',
          );
          coldStartAlertPayload = payload ?? coldStartAlertPayload ?? 'ALERT';
          return;
        }

        // If authenticated and on main app shell:
        // 1. Pop all pushed sub-routes on root navigator back to shell
        final navState = navigatorKey.currentState;
        if (navState != null) {
          try {
            navState.popUntil((route) => route.isFirst);
          } catch (_) {}
        }

        coldStartAlertPayload = null;

        // 2. Switch active shell route directly to Alarms tab
        appRouter.go(AppRoutePaths.alarms);

        // 3. Force refresh site summaries in Alarms tab
        WidgetsBinding.instance.addPostFrameCallback((_) {
          try {
            appRouter.go(AppRoutePaths.alarms);
            final currentCtx = navigatorKey.currentContext;
            if (currentCtx != null && currentCtx.mounted) {
              currentCtx.read<AlarmDevicesCubit>().loadSiteSummaries(
                forceLoading: true,
              );
            }
          } catch (_) {}
        });

        debugPrint(
          '✅ [AlertNotificationService] Successfully navigated to Alarms tab!',
        );
      } else {
        coldStartAlertPayload = payload ?? coldStartAlertPayload ?? 'ALERT';
      }
    } catch (e) {
      debugPrint('❌ [AlertNotificationService] Router navigation error: $e');
      if (isAppAuthenticated) {
        try {
          appRouter.go(AppRoutePaths.alarms);
        } catch (_) {}
      } else {
        coldStartAlertPayload = payload ?? coldStartAlertPayload ?? 'ALERT';
      }
    }
  }
}
