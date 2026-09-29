import 'package:flutter/material.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Stores the alert body if the app was cold-started from a notification.
/// This allows SplashScreen to navigate to the correct tab after authentication.
String? coldStartAlertPayload;
