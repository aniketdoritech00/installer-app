package com.doritech.di_cqur;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.AppOpsManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Process;
import android.provider.Settings;

import androidx.annotation.NonNull;

import java.util.List;

import android.accessibilityservice.AccessibilityServiceInfo;
import android.view.accessibility.AccessibilityManager;

import io.flutter.embedding.android.FlutterFragmentActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterFragmentActivity {

    public static final String NOTIF_CHANNEL_ID = "alarm_channel_v4";

    private static final String INSTALL_SOURCE_CHANNEL = "com.doritech.di_cqur/install_source";

    private static final String PERMISSION_SERVICE_CHANNEL = "di_cqur/permission_service";

    private static final String ALERT_CHANNEL = "com.doritech.di_cqur/alert";

    // Hidden AppOps string Android uses internally to gate "Restricted settings"
    // (Android 13+ / API 33). Undocumented, so it's wrapped in try/catch and
    // fails "open" (returns true / not-restricted) if it ever breaks on a future OS.
    private static final String OPSTR_ACCESS_RESTRICTED_SETTINGS = "android:access_restricted_settings";

    private MethodChannel methodChannel;
    private String pendingInitialAlert;

    public static void ensureChannel(Context context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return;
        }

        NotificationManager notificationManager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);

        if (notificationManager == null) {
            return;
        }

        notificationManager.deleteNotificationChannel("alert_channel");
        notificationManager.deleteNotificationChannel("alert_channel_v3");

        if (notificationManager.getNotificationChannel(NOTIF_CHANNEL_ID) != null) {
            return;
        }

        NotificationChannel channel = new NotificationChannel(NOTIF_CHANNEL_ID, "Emergency Alerts", NotificationManager.IMPORTANCE_HIGH);

        channel.setDescription("High priority SMS alarm alerts");
        channel.enableVibration(true);
        channel.setShowBadge(true);
        channel.setBypassDnd(true);
        channel.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);

        Uri sound = Uri.parse("android.resource://" + context.getPackageName() + "/raw/alert_alarm");

        channel.setSound(sound, new AudioAttributes.Builder().setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).setUsage(AudioAttributes.USAGE_ALARM).build());

        notificationManager.createNotificationChannel(channel);
    }

    public static void showAlarmNotification(Context context, String message, String sender) {
        ensureChannel(context);

        NotificationManager notificationManager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);

        if (notificationManager == null) {
            return;
        }

        Intent fullscreenIntent = new Intent(context, LockScreenAlertActivity.class);

        fullscreenIntent.putExtra("message", message);
        fullscreenIntent.putExtra("sender", sender);

        fullscreenIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);

        int pendingIntentFlags = android.app.PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? android.app.PendingIntent.FLAG_IMMUTABLE : 0);

        android.app.PendingIntent pendingIntent = android.app.PendingIntent.getActivity(context, (int) (System.currentTimeMillis() / 1000), fullscreenIntent, pendingIntentFlags);

        Notification.Builder builder = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O ? new Notification.Builder(context, NOTIF_CHANNEL_ID) : new Notification.Builder(context);

        builder.setSmallIcon(android.R.drawable.ic_dialog_alert).setContentTitle("ALERT from " + sender).setContentText(message).setPriority(Notification.PRIORITY_MAX).setCategory(Notification.CATEGORY_ALARM).setVisibility(Notification.VISIBILITY_PUBLIC).setAutoCancel(false).setOngoing(true).setFullScreenIntent(pendingIntent, true);

        notificationManager.notify((int) (System.currentTimeMillis() / 1000), builder.build());
    }

    private boolean isInstalledFromPlayStore() {
        String installer = null;

        try {
            android.content.pm.PackageManager packageManager = getPackageManager();

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                android.content.pm.InstallSourceInfo info = packageManager.getInstallSourceInfo(getPackageName());

                if (info != null) {
                    installer = info.getInstallingPackageName();
                }
            } else {
                installer = packageManager.getInstallerPackageName(getPackageName());
            }
        } catch (Exception e) {
            installer = null;
        }

        android.util.Log.d("ALARM_DEBUG", "Install Source: " + installer);

        return "com.android.vending".equals(installer);
    }

    private boolean isAccessibilityEnabled() {
        try {
            AccessibilityManager accessibilityManager = (AccessibilityManager) getSystemService(Context.ACCESSIBILITY_SERVICE);

            if (accessibilityManager == null) {
                return false;
            }

            List<AccessibilityServiceInfo> services = accessibilityManager.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK);

            if (services != null) {
                for (AccessibilityServiceInfo info : services) {
                    if (info.getResolveInfo() != null && info.getResolveInfo().serviceInfo != null && getPackageName().equals(info.getResolveInfo().serviceInfo.packageName)) {
                        return true;
                    }
                }
            }
        } catch (Exception e) {
            android.util.Log.e("ALARM_DEBUG", "Accessibility check error: " + e.getMessage());
        }

        return false;
    }

    /**
     * Best-effort check for Android 13+ "Restricted settings" state.
     * There is no official public API for this, so we use the hidden AppOps
     * string Android itself uses internally. If the check fails for any
     * reason (OEM variance, future OS change), we fail "open" (true / allowed)
     * rather than false-flagging every user as restricted.
     */
    private boolean isRestrictedSettingsAllowed() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return true;
        }

        try {
            AppOpsManager appOps = (AppOpsManager) getSystemService(Context.APP_OPS_SERVICE);

            if (appOps == null) {
                return true;
            }

            int mode = appOps.unsafeCheckOpNoThrow(OPSTR_ACCESS_RESTRICTED_SETTINGS, Process.myUid(), getPackageName());

            return mode == AppOpsManager.MODE_ALLOWED;
        } catch (Exception e) {
            android.util.Log.e("PERMISSION_DEBUG", "Restricted settings check failed: " + e.getMessage());

            return true;
        }
    }

    private void maybeRedirectToLockScreen(Intent intent) {
        if (intent == null) {
            return;
        }

        String message = intent.getStringExtra("message");
        String sender = intent.getStringExtra("sender");

        if (message == null || sender == null) {
            String payload = intent.getStringExtra("payload");

            if (payload != null && payload.contains("|||")) {
                String[] parts = payload.split("\\|\\|\\|", 2);

                sender = parts[0];
                message = parts[1];
            }
        }

        if (message != null && sender != null) {
            Intent lockIntent = new Intent(this, LockScreenAlertActivity.class);

            lockIntent.putExtra("message", message);
            lockIntent.putExtra("sender", sender);

            lockIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);

            startActivity(lockIntent);
        }
    }

    private void handleOpenAlertExtra(Intent intent, boolean isColdStart) {
        if (intent == null) {
            return;
        }

        boolean openAlert = intent.getBooleanExtra("open_alert", false);

        if (!openAlert) {
            return;
        }

        String body = intent.getStringExtra("body");

        if (body == null) {
            body = "";
        }

        if (isColdStart) {
            pendingInitialAlert = body;
        } else if (methodChannel != null) {
            methodChannel.invokeMethod("openAlertPage", body);
        }

        intent.removeExtra("open_alert");
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        methodChannel = new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "alert_channel");

        methodChannel.setMethodCallHandler((call, result) -> {
            if (call.method.equals("getInitialAlert")) {
                result.success(pendingInitialAlert);

                pendingInitialAlert = null;
            } else {
                result.notImplemented();
            }
        });

        handleOpenAlertExtra(getIntent(), true);

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), PERMISSION_SERVICE_CHANNEL).setMethodCallHandler((call, result) -> {
            switch (call.method) {

                case "getAndroidSdk":
                    result.success(Build.VERSION.SDK_INT);
                    break;

                case "isInstalledFromPlayStore":
                    result.success(isInstalledFromPlayStore());
                    break;

                case "isSmsPermissionRestricted":
                    // True when settings are NOT allowed (i.e. restricted)
                    result.success(!isRestrictedSettingsAllowed());
                    break;

                case "isRestrictedPermissionAllowed":
                    result.success(isRestrictedSettingsAllowed());
                    break;

                case "canUseFullScreenIntent":
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {

                        NotificationManager notificationManager = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);

                        result.success(notificationManager != null && notificationManager.canUseFullScreenIntent());
                    } else {
                        result.success(true);
                    }
                    break;

                case "openFullScreenIntentSettings":
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {

                        Intent intent = new Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT);

                        intent.setData(Uri.parse("package:" + getPackageName()));

                        startActivity(intent);

                        result.success(true);
                    } else {
                        result.success(false);
                    }
                    break;

                case "openRestrictedSettingsHelp":
                    try {
                        Intent intent = new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS);

                        intent.setData(Uri.parse("package:" + getPackageName()));

                        intent.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);

                        if (intent.resolveActivity(getPackageManager()) != null) {

                            startActivity(intent);

                            // NOTE: Android has no deep-link to the "Allow restricted
                            // settings" option — it lives inside the 3-dot overflow
                            // menu on this App Info screen. Show an in-app dialog on
                            // the Flutter side (before or after this call) telling the
                            // user to tap the top-right 3-dot menu, then
                            // "Allow restricted settings".
                            result.success(true);
                        } else {
                            result.error("SETTINGS_NOT_FOUND", "Android App Info Settings not available", null);
                        }
                    } catch (Exception e) {
                        android.util.Log.e("PERMISSION_DEBUG", "Failed to open App Info", e);

                        result.error("SETTINGS_ERROR", "Unable to open Android App Settings", e.getMessage());
                    }
                    break;

                default:
                    result.notImplemented();
            }
        });

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), INSTALL_SOURCE_CHANNEL).setMethodCallHandler((call, result) -> {
            if ("getSdkInt".equals(call.method)) {
                result.success(Build.VERSION.SDK_INT);
            } else if ("isInstalledFromPlayStore".equals(call.method)) {
                result.success(isInstalledFromPlayStore());
            } else {
                result.notImplemented();
            }
        });

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "restricted_permission").setMethodCallHandler((call, result) -> {
            if ("isRestrictedPermissionAllowed".equals(call.method)) {
                result.success(isRestrictedSettingsAllowed());
            } else {
                result.notImplemented();
            }
        });

        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "com.doritech.di_cqur/alarm").setMethodCallHandler((call, result) -> {
            if (call.method.equals("stopActiveAlarm")) {
                try {
                    LockScreenAlertActivity.stopActiveAlarm(getApplicationContext());

                    result.success("Alarm cleared successfully");
                } catch (Exception e) {
                    result.error("ALARM_ERROR", "Failed to stop alarm", e.getMessage());
                }
            } else {
                result.notImplemented();
            }
        });

        SimSmsHandler.register(flutterEngine, this);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        ensureChannel(this);

        maybeRedirectToLockScreen(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);

        setIntent(intent);

        maybeRedirectToLockScreen(intent);

        handleOpenAlertExtra(intent, false);
    }

    public static class AlarmReceiver extends BroadcastReceiver {

        @Override
        public void onReceive(Context context, Intent intent) {
            showAlarmNotification(context, intent.getStringExtra("message"), intent.getStringExtra("sender"));
        }
    }
}