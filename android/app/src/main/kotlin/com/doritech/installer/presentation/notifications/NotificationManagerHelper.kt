package com.doritech.installer.presentation.notifications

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
import com.doritech.installer.R
import com.doritech.installer.alerts.LockScreenAlertActivity
import com.doritech.installer.core.NativeConstants
import java.util.Locale

/**
 * Presentation Layer Notification Manager handling notification channels and posting.
 */
object NotificationManagerHelper {

    private const val TAG = "NotificationManagerHelper"
    private const val COMMAND_CHANNEL_ID = "command_retry_channel_v1"
    private const val ZONE_FAULT_CHANNEL_ID = "panel_zone_faults_v1"
    private const val COMMAND_NOTIFICATION_ID_BASE = 10_000
    private const val COMMAND_NOTIFICATION_ID_RANGE = 1_000_000L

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
    fun showZoneFaultNotification(context: Context, sender: String, siteName: String, body: String) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val channelId = ZONE_FAULT_CHANNEL_ID
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(
                    channelId,
                    "Panel Alerts",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Open, short, isolate, and hooter-open alerts from alarm panels"
                    enableVibration(true)
                    lockscreenVisibility = Notification.VISIBILITY_PRIVATE
                }
            )
        }

        val intent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
            putExtra("open_zone_fault", true)
            putExtra("sender", sender)
            putExtra("siteName", siteName)
            putExtra("body", body)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        } ?: return
        val notificationId = statusNotificationIdCounter++
        if (statusNotificationIdCounter > NativeConstants.STATUS_NOTIFICATION_END_ID) {
            statusNotificationIdCounter = NativeConstants.STATUS_NOTIFICATION_START_ID
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            notificationId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val displayName = siteName.ifBlank { sender }
        val cleanBody = body
            .replace("DIGITALS ALERT:", "", ignoreCase = true)
            .replace("DIGITALS ALERT", "", ignoreCase = true)
            .trim()
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        builder.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Panel Alert: $displayName")
            .setContentText(cleanBody)
            .setStyle(Notification.BigTextStyle().bigText(cleanBody))
            .setPriority(Notification.PRIORITY_HIGH)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
        nm.notify(notificationId, builder.build())
    }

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
    }

    @JvmStatic
    fun cancelZoneFaultNotifications(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        nm.activeNotifications
            .filter { it.notification.channelId == ZONE_FAULT_CHANNEL_ID }
            .forEach { nm.cancel(it.id) }
    }

    @JvmStatic
    fun cancelCommandProcessing(context: Context) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        nm?.cancel(NativeConstants.COMMAND_NOTIFICATION_ID)
    }

    @JvmStatic
    fun showCommandAttempt(
        context: Context,
        commandId: Long,
        commandKey: String,
        attempt: Int,
        maxAttempts: Int,
        deadlineAt: Long?
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        ensureCommandChannel(nm)

        val notificationId = commandNotificationId(commandId)
        val commandName = commandKey
            .replace(Regex("([a-z])([A-Z])"), "\$1 \$2")
            .replace('_', ' ')
            .trim()
            .ifEmpty { "Panel command" }
        val remainingMs = (deadlineAt ?: System.currentTimeMillis()) - System.currentTimeMillis()
        val contentText = when {
            deadlineAt == null -> "Attempt $attempt of $maxAttempts • waiting for response"
            remainingMs > 0 -> {
                val totalSeconds = (remainingMs + 999L) / 1000L
                val timeRemaining = String.format(
                    Locale.getDefault(),
                    "%02d:%02d",
                    totalSeconds / 60,
                    totalSeconds % 60
                )
                "Attempt $attempt of $maxAttempts • next attempt in $timeRemaining"
            }
            attempt < maxAttempts -> "Attempt $attempt timed out • starting attempt ${attempt + 1}"
            else -> "Attempt $attempt timed out • completing command"
        }

        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentIntent = launchIntent?.let {
            PendingIntent.getActivity(
                context,
                notificationId,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        val builder = commandNotificationBuilder(context)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Command sent: $commandName")
            .setContentText(contentText)
            .setStyle(Notification.BigTextStyle().bigText(contentText))
            .setCategory(Notification.CATEGORY_STATUS)
            .setShowWhen(false)
            .setOngoing(true)
            .setOnlyAlertOnce(true)

        if (contentIntent != null) {
            builder.setContentIntent(contentIntent)
        }
        val notification = builder.build().apply {
            flags = flags or Notification.FLAG_ONGOING_EVENT or Notification.FLAG_NO_CLEAR
        }
        nm.notify(notificationId, notification)
    }

    @JvmStatic
    fun cancelCommandNotification(context: Context, commandId: Long) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        nm?.cancel(commandNotificationId(commandId))
    }

    @JvmStatic
    fun buildCommandServiceNotification(context: Context): Notification {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        if (nm != null) {
            ensureCommandChannel(nm)
        }
        return commandNotificationBuilder(context)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Panel commands running")
            .setContentText("Retry monitoring continues while the app is closed.")
            .setCategory(Notification.CATEGORY_SERVICE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
            .apply {
                flags = flags or Notification.FLAG_ONGOING_EVENT or Notification.FLAG_NO_CLEAR
            }
    }

    private fun ensureCommandChannel(notificationManager: NotificationManager) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notificationManager.createNotificationChannel(
                NotificationChannel(
                    COMMAND_CHANNEL_ID,
                    "Command retries",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Progress and retry timing for panel commands"
                    setShowBadge(false)
                    lockscreenVisibility = Notification.VISIBILITY_PRIVATE
                }
            )
        }
    }

    private fun commandNotificationBuilder(context: Context): Notification.Builder =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, COMMAND_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

    private fun commandNotificationId(commandId: Long): Int =
        COMMAND_NOTIFICATION_ID_BASE + (commandId % COMMAND_NOTIFICATION_ID_RANGE).toInt()
}
