import 'package:di_cqur/core/router/app_router.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/screens/alarms_devices/cubit/alarm_devices_cubit.dart';

class AlertNotificationService {
  AlertNotificationService._();
  static final AlertNotificationService instance = AlertNotificationService._();

  static const MethodChannel _alertChannel =
      MethodChannel('com.doritech.di_cqur/alert');

  Future<void> init() async {
    // 1. Set method call handler for incoming native alerts while app is running / resumed
    _alertChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAlertReceived') {
        final payload = call.arguments?.toString();
        debugPrint(
          '🚨 [AlertNotificationService] onAlertReceived invoked natively: $payload',
        );
        // Do NOT stop siren audio on notification tap — keep playing until RESET or item tap
        _navigateToAlarmsScreen(payload: payload);
      }
    });

    // 2. Check for cold start initial alert payload
    try {
      final String? initialAlert =
          await _alertChannel.invokeMethod<String>('getInitialAlert');
      if (initialAlert != null && initialAlert.isNotEmpty) {
        debugPrint(
          '🚨 [AlertNotificationService] Cold start alert received: $initialAlert',
        );
        coldStartAlertPayload = initialAlert;
        // Do NOT stop siren audio on cold start tap — keep playing until RESET or item tap
      }
    } catch (e) {
      debugPrint('Error getting initial alert: $e');
    }
  }

  void _navigateToAlarmsScreen({String? payload}) {
    try {
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        final location = GoRouterState.of(context).matchedLocation;
        if (location == AppRoutePaths.splash) {
          debugPrint(
            '🚨 [AlertNotificationService] App on splash screen, awaiting PIN/Biometric authentication...',
          );
          coldStartAlertPayload = payload ?? coldStartAlertPayload ?? 'ALERT';
          return;
        }
      }

      // If any dialog, modal bottom sheet, or pushed route is open, dismiss it
      while (navigatorKey.currentState?.canPop() == true) {
        navigatorKey.currentState?.pop();
      }

      appRouter.go(AppRoutePaths.alarms);

      // Force refresh site summaries in Alarms tab
      final currentCtx = navigatorKey.currentContext;
      if (currentCtx != null && currentCtx.mounted) {
        try {
          currentCtx.read<AlarmDevicesCubit>().loadSiteSummaries(forceLoading: true);
        } catch (_) {}
      }

      debugPrint(
        '✅ [AlertNotificationService] Navigated to Alarms screen via appRouter.go',
      );
    } catch (e) {
      debugPrint('❌ [AlertNotificationService] Router navigation error: $e');
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        final location = GoRouterState.of(context).matchedLocation;
        if (location != AppRoutePaths.splash) {
          context.go(AppRoutePaths.alarms);
        }
      }
    }
  }
}

