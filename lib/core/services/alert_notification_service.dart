import 'package:di_cqur/core/router/app_router.dart';
import 'package:di_cqur/core/router/route_names.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:go_router/go_router.dart';

class AlertNotificationService {
  AlertNotificationService._();
  static final AlertNotificationService instance = AlertNotificationService._();

  static const MethodChannel _alertChannel =
      MethodChannel('com.doritech.di_cqur/alert');

  Future<void> init() async {
    // 1. Set method call handler for incoming native alerts while app is running / resumed
    _alertChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAlertReceived') {
        debugPrint(
          '🚨 [AlertNotificationService] onAlertReceived invoked natively: ${call.arguments}',
        );
        // Do NOT stop siren audio on notification tap — keep playing until RESET or item tap
        _navigateToAlarmsScreen();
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

  void _navigateToAlarmsScreen() {
    try {
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        final location = GoRouterState.of(context).matchedLocation;
        if (location == AppRoutePaths.splash) {
          debugPrint(
            '🚨 [AlertNotificationService] App on splash screen, awaiting PIN/Biometric authentication...',
          );
          return;
        }
      }
      appRouter.go(AppRoutePaths.alarms);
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
