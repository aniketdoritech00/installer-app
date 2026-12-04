import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionUIContent {
  final String title;
  final String rationale;
  final String denied;
  final IconData icon;
  final Color color;
  final String actionText;

  const PermissionUIContent({
    required this.title,
    required this.rationale,
    required this.denied,
    required this.icon,
    required this.color,
    this.actionText = 'Allow',
  });
}

class PermissionManager {
  PermissionManager._();

  static PermissionUIContent getDetails(Permission permission) {
    if (permission == Permission.sms) {
      return const PermissionUIContent(
        title: 'SMS Access',
        rationale:
            'SMS access is essential to send encrypted '
            'control commands to your security panel '
            'and receive immediate status updates.',
        denied:
            'SMS permission is mandatory for remote '
            'panel control. Please enable it in Settings '
            'to continue.',
        icon: Icons.sms_rounded,
        color: Colors.blue,
      );
    }

    if (permission == Permission.phone) {
      return const PermissionUIContent(
        title: 'Phone Identity',
        rationale:
            'Phone state access is required to securely '
            'identify your authorized SIM card for '
            'authenticated communication.',
        denied:
            'Device identity is required to verify your '
            'SIM security. Please enable Phone permission '
            'in Settings.',
        icon: Icons.phone_android_rounded,
        color: Colors.blue,
      );
    }

    if (permission == Permission.notification) {
      return const PermissionUIContent(
        title: 'Alarm Notifications',
        rationale:
            'Enable notifications to stay informed with '
            'instant security alerts, tamper warnings, '
            'and system updates.',
        denied:
            'Security alerts cannot be delivered without '
            'notifications. Please enable them in App Info.',
        icon: Icons.notifications_active_rounded,
        color: Colors.blue,
      );
    }

    if (permission == Permission.storage) {
      return const PermissionUIContent(
        title: 'Storage Access',
        rationale:
            'Storage access is required to export '
            'your security command logs and reports '
            'as Excel files to your Downloads folder.',
        denied:
            'Reports cannot be saved without storage '
            'permission. Please enable it in Settings.',
        icon: Icons.folder_shared_rounded,
        color: Colors.blue,
      );
    }

    if (permission == Permission.ignoreBatteryOptimizations) {
      return PermissionUIContent(
        title: '24/7 Protection',
        rationale:
            'To ensure alerts are never delayed, please '
            'allow DI-CQUR to bypass battery restrictions.',
        denied:
            'Battery optimization may stop background '
            'alert listeners. Please set usage to '
            '\'Unrestricted\'.',
        icon: Icons.battery_saver_rounded,
        color: Colors.blue.shade700,
      );
    }

    return const PermissionUIContent(
      title: 'Security Permission',
      rationale:
          'This permission is mandatory for your '
          'security system to function correctly.',
      denied:
          'A required security permission is disabled. '
          'Please enable it in App Settings.',
      icon: Icons.security_rounded,
      color: Colors.blueGrey,
    );
  }

  static PermissionUIContent getOverlayDetails() {
    return PermissionUIContent(
      title: 'Emergency Overlay',
      rationale:
          'Needed to show high-priority intrusion '
          'alerts over your lock screen and other apps.',
      denied:
          'Intrusion screens will not show on top of '
          'other apps until "Display over other apps" '
          'is enabled.',
      icon: Icons.notification_important_rounded,
      color: Colors.orange.shade800,
      actionText: 'Enable Overlay',
    );
  }

  static PermissionUIContent getRestrictedDetails() {
    return PermissionUIContent(
      title: 'Restricted Settings',
      rationale:
          'Android has blocked sensitive permissions '
          'because this app was side-loaded.\n\n'
          'IF YOU DON\'T SEE THE 3-DOT MENU:\n'
          '1. In Settings, go to "Permissions" > "SMS".\n'
          '2. Try to enable it there. It will say "Restricted".\n'
          '3. NOW go back to the main App Info screen.\n'
          '4. The ⋮ (3-dot menu) should now appear at the top-right.\n'
          '5. Select "Allow restricted settings".',
      denied:
          'System restriction is active. If the 3-dot menu is '
          'missing, try enabling SMS in Permissions first.',
      icon: Icons.gpp_maybe_rounded,
      color: Colors.red.shade700,
      actionText: 'Open Settings',
    );
  }

  static PermissionUIContent getFullScreenDetails() {
    return PermissionUIContent(
      title: 'Lock Screen High-Alerts',
      rationale:
          'Android 14 needs permission to show '
          'full-screen sirens when your phone is locked.',
      denied:
          'Lock screen sirens are disabled. Alerts '
          'will show only as standard notifications.',
      icon: Icons.notification_important_rounded,
      color: Colors.blue.shade800,
      actionText: 'Go to Settings',
    );
  }
}
