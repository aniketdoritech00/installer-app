import 'package:material_ui/material_ui.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Global authentication session flag.
/// Ensures NO destination screen (Alarms/Devices) can be accessed without passing PIN/Biometric verification first.
bool isAppAuthenticated = false;

/// Stores the alert body if the app was started/opened before authentication.
/// This allows SplashScreen / AuthGateway to navigate to the Alarms tab ONLY AFTER authentication succeeds.
String? coldStartAlertPayload;

/// Stores the status report payload if the app was opened via Status Notification tap before authentication.
/// Allows SplashScreen / AuthGateway to navigate to the Health tab ONLY AFTER authentication succeeds.
Map? coldStartStatusPayload;

/// Stores a zone fault notification payload until the user completes authentication.
Map? coldStartZoneFaultPayload;
