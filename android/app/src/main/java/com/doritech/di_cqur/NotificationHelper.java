package com.doritech.di_cqur;

import android.app.*;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.media.AudioAttributes;

public class NotificationHelper {
    private static final String CHANNEL_ID = "alert_channel_v5";
    public static void showAlert(Context context, String sender, String siteName, String body) {
        // Start the continuous alarm sound using our static MediaPlayer
        LockScreenAlertActivity.startAlarmSound(context);

        NotificationManager nm = (NotificationManager)
                context.getSystemService(Context.NOTIFICATION_SERVICE);

        String displaySender = (siteName != null && !siteName.isEmpty()) ? siteName : sender;

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID, "Security Alerts", NotificationManager.IMPORTANCE_HIGH);
            // Set the notification channel sound to null to prevent double playing and cutting off
            channel.setSound(null, null);
            channel.enableVibration(true);
            channel.setBypassDnd(true);
            channel.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
            nm.createNotificationChannel(channel);
        }

        Intent fullScreenIntent = new Intent(context, LockScreenAlertActivity.class);
        fullScreenIntent.putExtra("sender", sender);
        fullScreenIntent.putExtra("siteName", siteName);
        fullScreenIntent.putExtra("body", body);
        fullScreenIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);

        PendingIntent fullScreenPendingIntent = PendingIntent.getActivity(
                context, 0, fullScreenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Notification.Builder builder = new Notification.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("Security Alert: " + displaySender)
                .setContentText(body)
                .setPriority(Notification.PRIORITY_MAX)
                .setCategory(Notification.CATEGORY_ALARM)
                .setFullScreenIntent(fullScreenPendingIntent, true)
                .setContentIntent(fullScreenPendingIntent)
                .setAutoCancel(true);

        nm.notify(1001, builder.build());
    }



//    public static void showAlert(Context context, String sender, String body) {
//        NotificationManager nm = (NotificationManager)
//                context.getSystemService(Context.NOTIFICATION_SERVICE);
//
//        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
//            NotificationChannel channel = new NotificationChannel(
//                    CHANNEL_ID, "Security Alerts", NotificationManager.IMPORTANCE_HIGH);
////            channel.setSound(
////                    Uri.parse("android.resource://" + context.getPackageName() + "/raw/alert_alarm"),
////                    null
////            );
//            channel.setSound(
//                    Uri.parse("android.resource://" + context.getPackageName() + "/raw/alert_alarm"),
//                    new AudioAttributes.Builder()
//                            .setUsage(AudioAttributes.USAGE_ALARM)
//                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
//                            .build());
//            channel.setBypassDnd(true);
//            channel.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
//            nm.createNotificationChannel(channel);
//        }
//
//        Intent fullScreenIntent = new Intent(context, LockScreenAlertActivity.class);
//        fullScreenIntent.putExtra("sender", sender);
//        fullScreenIntent.putExtra("body", body);
//        fullScreenIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
//
//        PendingIntent fullScreenPendingIntent = PendingIntent.getActivity(
//                context, 0, fullScreenIntent,
//                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
//
//        Notification.Builder builder = new Notification.Builder(context, CHANNEL_ID)
//                .setSmallIcon(R.mipmap.ic_launcher)
//                .setContentTitle("Security Alert")
//                .setContentText(body)
//                .setPriority(Notification.PRIORITY_MAX)
//                .setCategory(Notification.CATEGORY_ALARM)
//                .setFullScreenIntent(fullScreenPendingIntent, true)
//                .setContentIntent(fullScreenPendingIntent)
//                .setAutoCancel(true);
//
//        nm.notify(1001, builder.build());
//    }
}