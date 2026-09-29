package com.doritech.di_cqur.alerts

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import com.doritech.di_cqur.R

/**
 * Manages high-priority security notifications and full-screen intent launches.
 */
object NotificationHelper {
    private const val CHANNEL_ID = "alert_channel_v5"
    private const val NOTIFICATION_ID = 1001

    @JvmStatic
    fun showAlert(context: Context, sender: String, siteName: String?, body: String) {
        // Start siren sound loop via MediaPlayer
        LockScreenAlertActivity.startAlarmSound(context)

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val displaySender = if (!siteName.isNullOrEmpty()) siteName else sender

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Security Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                setSound(null, null)
                enableVibration(true)
                setBypassDnd(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(channel)
        }

        val fullScreenIntent = Intent(context, LockScreenAlertActivity::class.java).apply {
            putExtra("sender", sender)
            putExtra("siteName", siteName)
            putExtra("body", body)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }

        val pendingIntentFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val fullScreenPendingIntent = PendingIntent.getActivity(
            context,
            0,
            fullScreenIntent,
            pendingIntentFlags
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        builder.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Security Alert: $displaySender")
            .setContentText(body)
            .setPriority(Notification.PRIORITY_MAX)
            .setCategory(Notification.CATEGORY_ALARM)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .setContentIntent(fullScreenPendingIntent)
            .setAutoCancel(true)

        nm.notify(NOTIFICATION_ID, builder.build())
    }

    @JvmStatic
    fun cancelAlert(context: Context) {
        LockScreenAlertActivity.stopActiveAlarm(context)
        LockScreenAlertActivity.dismissLockScreenActivity()
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        nm?.cancel(NOTIFICATION_ID)
        nm?.cancelAll()
    }
}
