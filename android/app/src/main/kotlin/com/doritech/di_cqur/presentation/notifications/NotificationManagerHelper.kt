package com.doritech.di_cqur.presentation.notifications

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.util.Log
import com.doritech.di_cqur.R
import com.doritech.di_cqur.alerts.LockScreenAlertActivity
import com.doritech.di_cqur.core.NativeConstants

/**
 * Presentation Layer Notification Manager handling notification channels and posting.
 */
object NotificationManagerHelper {

    private const val TAG = "NotificationManagerHelper"

    @JvmStatic
    fun showAlert(context: Context, sender: String, siteName: String?, body: String) {
        LockScreenAlertActivity.startAlarmSound(context)

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val displaySender = if (siteName.isNullOrEmpty() == false) siteName else sender
        val soundUri = android.net.Uri.parse("android.resource://${context.packageName}/raw/alert_alarm")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NativeConstants.ALARM_CHANNEL_ID,
                "Security Alerts",
                NotificationManager.IMPORTANCE_HIGH
            )
            channel.description = "Emergency security panel alarms"
            channel.setSound(
                soundUri,
                android.media.AudioAttributes.Builder()
                    .setUsage(android.media.AudioAttributes.USAGE_ALARM)
                    .setContentType(android.media.AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            channel.enableVibration(true)
            channel.vibrationPattern = longArrayOf(0, 500, 200, 500, 200, 1000)
            channel.setBypassDnd(true)
            channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            nm.createNotificationChannel(channel)
        }

        val fullScreenIntent = Intent(context, LockScreenAlertActivity::class.java).apply {
            putExtra("sender", sender)
            putExtra("siteName", siteName)
            putExtra("body", body)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }

        val pendingIntentFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val fullScreenPendingIntent = PendingIntent.getActivity(
            context,
            0,
            fullScreenIntent,
            pendingIntentFlags
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, NativeConstants.ALARM_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        builder.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Security Alert: $displaySender")
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setPriority(Notification.PRIORITY_MAX)
            .setCategory(Notification.CATEGORY_ALARM)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .setContentIntent(fullScreenPendingIntent)
            .setAutoCancel(true)

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            builder.setSound(soundUri)
        }

        nm.notify(NativeConstants.ALARM_NOTIFICATION_ID, builder.build())

        try {
            context.startActivity(fullScreenIntent)
        } catch (_: Exception) {
            Log.e(TAG, "Failed to launch LockScreenAlertActivity directly")
        }
    }

    private var statusNotificationIdCounter = NativeConstants.STATUS_NOTIFICATION_START_ID

    @JvmStatic
    fun showStatusNotification(context: Context, sender: String, siteName: String, body: String) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NativeConstants.STATUS_CHANNEL_ID,
                "Panel Status Updates",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Status reports from alarm panels"
                enableVibration(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(channel)
        }

        val pm = context.packageManager
        val intent = pm.getLaunchIntentForPackage(context.packageName)?.apply {
            putExtra("open_status", true)
            putExtra("sender", sender)
            putExtra("siteName", siteName)
            putExtra("body", body)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }

        val pendingIntent = PendingIntent.getActivity(
            context,
            statusNotificationIdCounter,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val cleanBody = body
            .replace("DIGITALS ALERT:", "", ignoreCase = true)
            .replace("DIGITALS ALERT", "", ignoreCase = true)
            .trim()

        val displayTitle = if (siteName.isNotBlank()) "Panel Status: $siteName" else "Panel Status: $sender"

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, NativeConstants.STATUS_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        builder.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(displayTitle)
            .setContentText(cleanBody)
            .setStyle(Notification.BigTextStyle().bigText(cleanBody))
            .setPriority(Notification.PRIORITY_HIGH)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)

        val notificationId = statusNotificationIdCounter++
        if (statusNotificationIdCounter > NativeConstants.STATUS_NOTIFICATION_END_ID) {
            statusNotificationIdCounter = NativeConstants.STATUS_NOTIFICATION_START_ID
        }

        nm.notify(notificationId, builder.build())
        Log.i(TAG, "Status notification posted: $displayTitle (ID: $notificationId)")
    }

    @JvmStatic
    fun cancelAlert(context: Context) {
        LockScreenAlertActivity.stopActiveAlarm(context)
        LockScreenAlertActivity.dismissLockScreenActivity()
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        nm?.cancel(NativeConstants.ALARM_NOTIFICATION_ID)
        nm?.cancelAll()
        cancelCommandProcessing(context)
    }

    @JvmStatic
    fun cancelCommandProcessing(context: Context) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        nm?.cancel(NativeConstants.COMMAND_NOTIFICATION_ID)
    }
}

