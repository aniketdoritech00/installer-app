package com.doritech.di_cqur;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.WindowManager;
import androidx.annotation.NonNull;

import io.flutter.embedding.android.FlutterFragmentActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugins.GeneratedPluginRegistrant;

public class MainActivity extends FlutterFragmentActivity {
    private static final String INSTALL_SOURCE_CHANNEL = "com.doritech.di_cqur/install_source";
    private MethodChannel methodChannel;
    private static final String ALERT_CHANNEL    = "com.doritech.di_cqur/alert";
    public  static final String NOTIF_CHANNEL_ID = "alarm_channel_v4";

    // ===== ADDED: holds the alert body when the app is cold-started by tapping =====
    // ===== the notification / lock-screen "View in App" button. Dart side     =====
    // ===== fetches this once via getInitialAlert() after the engine is ready.  =====
    private String pendingInitialAlert;

    private boolean isInstalledFromPlayStore() {
        String installer = null;
        try {
            android.content.pm.PackageManager pm = getPackageManager();
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                android.content.pm.InstallSourceInfo info = pm.getInstallSourceInfo(getPackageName());
                installer = info.getInstallingPackageName();
            } else {
                installer = pm.getInstallerPackageName(getPackageName());
            }
        } catch (Exception e) {
            installer = null;
        }
        return "com.android.vending".equals(installer);
    }


    // ─────────────────────────────────────────────────────────────────────────
    // Inner BroadcastReceiver (not used in current flow but kept for future)
    // ─────────────────────────────────────────────────────────────────────────

    public static class AlarmReceiver extends BroadcastReceiver {
        @Override
        public void onReceive(Context context, Intent intent) {
            showAlarmNotification(
                    context,
                    intent.getStringExtra("message"),
                    intent.getStringExtra("sender")
            );
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Channel setup
    // ─────────────────────────────────────────────────────────────────────────
    public static void ensureChannel(Context ctx) {

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return;
        NotificationManager nm =
                (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
        nm.deleteNotificationChannel("alert_channel");
        nm.deleteNotificationChannel("alert_channel_v3");
        if (nm.getNotificationChannel(NOTIF_CHANNEL_ID) != null) return;

        NotificationChannel ch = new NotificationChannel(
                NOTIF_CHANNEL_ID, "Emergency Alerts",
                NotificationManager.IMPORTANCE_HIGH
        );
        ch.setDescription("High priority SMS alarm alerts");
        ch.enableVibration(true);
        ch.setShowBadge(true);
        ch.setBypassDnd(true);
        ch.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);

        Uri sound = Uri.parse(
                "android.resource://" + ctx.getPackageName() + "/raw/alert_alarm"
        );
        if (sound == null)
            sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE);
        ch.setSound(sound, new AudioAttributes.Builder()
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .setUsage(AudioAttributes.USAGE_ALARM)
                .build());
        nm.createNotificationChannel(ch);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Build and post notification → fullScreenIntent → LockScreenAlertActivity
    // ─────────────────────────────────────────────────────────────────────────
    public static void showAlarmNotification(Context ctx, String message, String sender) {
        ensureChannel(ctx);
        NotificationManager nm =
                (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);

        Intent fsi = new Intent(ctx, LockScreenAlertActivity.class);
        fsi.putExtra("message", message);
        fsi.putExtra("sender",  sender);
        fsi.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);

        int piFlags = PendingIntent.FLAG_UPDATE_CURRENT
                | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M
                ? PendingIntent.FLAG_IMMUTABLE : 0);

        PendingIntent pi = PendingIntent.getActivity(
                ctx, (int)(System.currentTimeMillis() / 1000), fsi, piFlags);

        Notification.Builder b =
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                        ? new Notification.Builder(ctx, NOTIF_CHANNEL_ID)
                        : new Notification.Builder(ctx);

        b.setSmallIcon(android.R.drawable.ic_dialog_alert)
                .setContentTitle(" ALERT from " + sender)
                .setContentText(message)
                .setPriority(Notification.PRIORITY_MAX)
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setAutoCancel(false)
                .setOngoing(true)
                .setFullScreenIntent(pi, true);

        nm.notify((int)(System.currentTimeMillis() / 1000), b.build());
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Intercept FLN fullScreenIntent
    // ─────────────────────────────────────────────────────────────────────────
    private void maybeRedirectToLockScreen(Intent intent) {
        if (intent == null) return;

        String message = intent.getStringExtra("message");
        String sender  = intent.getStringExtra("sender");

        if ((message == null || sender == null)) {
            String payload = intent.getStringExtra("payload");
            if (payload != null && payload.contains("|||")) {
                String[] parts = payload.split("\\|\\|\\|", 2);
                sender  = parts[0];
                message = parts[1];
            }
        }

        if (message != null && sender != null) {
            Intent lockIntent = new Intent(this, LockScreenAlertActivity.class);
            lockIntent.putExtra("message", message);
            lockIntent.putExtra("sender",  sender);
            lockIntent.addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP
            );
            startActivity(lockIntent);
        }
    }

    private void handleOpenAlertExtra(Intent intent, boolean isColdStart) {
        if (intent == null) return;
        boolean openAlert = intent.getBooleanExtra("open_alert", false);
        android.util.Log.d("ALARM_DEBUG", "handleOpenAlertExtra: openAlert=" + openAlert + " isColdStart=" + isColdStart);
        if (!openAlert) return;

        String body = intent.getStringExtra("body");
        if (body == null) body = "";
        android.util.Log.d("ALARM_DEBUG", "handleOpenAlertExtra: body=" + body);

        if (isColdStart) {
            pendingInitialAlert = body;
            android.util.Log.d("ALARM_DEBUG", "handleOpenAlertExtra: stored in pendingInitialAlert");
        } else if (methodChannel != null) {
            android.util.Log.d("ALARM_DEBUG", "handleOpenAlertExtra: invoking openAlertPage");
            methodChannel.invokeMethod("openAlertPage", body);
        }

        intent.removeExtra("open_alert");
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Flutter engine — foreground MethodChannel only
    // ─────────────────────────────────────────────────────────────────────────
    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        methodChannel = new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), "alert_channel");

        methodChannel.setMethodCallHandler((call, result) -> {
            if (call.method.equals("getInitialAlert")) {
                result.success(pendingInitialAlert);
                pendingInitialAlert = null; // consume once
            } else {
                result.notImplemented();
            }
        });

        handleOpenAlertExtra(getIntent(), true);

        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), INSTALL_SOURCE_CHANNEL
        ).setMethodCallHandler((call, result) -> {
            if ("isInstalledFromPlayStore".equals(call.method)) {
                result.success(isInstalledFromPlayStore());
            } else {
                result.notImplemented();
            }
        });

        // =====================================================================
        // ===== ADDED FOR STOPPING ALARM: Flutter se aane wali command ko sune
        // =====================================================================
        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(), "com.doritech.di_cqur/alarm"
        ).setMethodCallHandler((call, result) -> {
            if (call.method.equals("stopActiveAlarm")) {
                try {
                    // Dhyan dein: Agar aapka stopActiveAlarm() LockScreenAlertActivity mein hai,
                    // toh LockScreenAlertActivity.stopActiveAlarm() call karein.
                    LockScreenAlertActivity.stopActiveAlarm(getApplicationContext());
                    result.success("Alarm and notifications cleared successfully");
                } catch (Exception e) {
                    result.error("ALARM_ERROR", "Failed to stop alarm", e.getMessage());
                }
            } else {
                result.notImplemented();
            }
        });
        // =====================================================================
        // ===== ADDED: SIM select + SMS send channel =====
        SimSmsHandler.register(flutterEngine, this);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        getWindow().addFlags(
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON   |
                        WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD |
                        WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED |
                        WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        );
        super.onCreate(savedInstanceState);
        ensureChannel(this);
        maybeRedirectToLockScreen(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        maybeRedirectToLockScreen(intent);
        handleOpenAlertExtra(intent, false);
    }
}