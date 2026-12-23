package com.doritech.installer.sms

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.telephony.SmsManager
import android.util.Log
import com.doritech.installer.core.DatabaseFactory
import com.doritech.installer.core.NativeConstants
import com.doritech.installer.data.local.CommandLocalDataSource
import com.doritech.installer.presentation.notifications.NotificationManagerHelper
import java.util.concurrent.Executors

/**
 * Production-grade BroadcastReceiver that executes command retries natively via SmsManager
 * even when the Flutter app is completely killed or closed by the user.
 * Dynamically resolves response timeout duration from shared preferences.
 */
class CommandRetryReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val pendingResult = goAsync()
        var wakeLock: PowerManager.WakeLock? = null
        try {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            wakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "DiCqur:CommandRetryWakeLock")
            wakeLock?.acquire(10000)
        } catch (error: Exception) {
            Log.e(TAG, "Failed to acquire WakeLock", error)
        }

        executor.execute {
            try {
                val safeIntent: Intent? = intent
                val action = safeIntent?.action
                val panelId = safeIntent?.getLongExtra(EXTRA_PANEL_ID, -1L) ?: -1L
                val commandId = safeIntent?.getLongExtra(EXTRA_COMMAND_ID, -1L) ?: -1L

                Log.i(TAG, "CommandRetryReceiver onReceive action=$action panelId=$panelId commandId=$commandId")

                when (action) {
                    ACTION_SCHEDULE_RETRY, ACTION_TIMEOUT_CHECK -> {
                        if (commandId != -1L && panelId != -1L) {
                            processTimeoutCheck(context, commandId, panelId)
                        } else {
                            processAllActiveCommands(context)
                        }
                    }
                    ACTION_CANCEL_PANEL -> {
                        if (panelId != -1L) {
                            cancelAlarm(context, panelId)
                        }
                    }
                    ACTION_CHECK_ALL -> {
                        processAllActiveCommands(context)
                    }
                }
            } catch (error: Exception) {
                Log.e(TAG, "Error in CommandRetryReceiver background execution", error)
            } finally {
                try {
                    wakeLock?.let {
                        if (it.isHeld) it.release()
                    }
                } catch (error: Exception) {
                    Log.e(TAG, "Failed to release WakeLock", error)
                }
                pendingResult.finish()
            }
        }
    }

    companion object {
        private const val TAG = "CommandRetryReceiver"
        private val executor = Executors.newSingleThreadExecutor()

        const val ACTION_SCHEDULE_RETRY = NativeConstants.ACTION_SCHEDULE_RETRY
        const val ACTION_TIMEOUT_CHECK = NativeConstants.ACTION_TIMEOUT_CHECK
        const val ACTION_CANCEL_PANEL = NativeConstants.ACTION_CANCEL_PANEL
        const val ACTION_CHECK_ALL = NativeConstants.ACTION_CHECK_ALL

        const val EXTRA_PANEL_ID = NativeConstants.EXTRA_PANEL_ID
        const val EXTRA_COMMAND_ID = NativeConstants.EXTRA_COMMAND_ID

        private fun getDynamicTimeoutMs(context: Context): Long {
            return try {
                val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val defaultSeconds = NativeConstants.DEFAULT_RESPONSE_TIMEOUT_MS / 1000L
                val valLong = prefs.getLong("flutter.response_timeout_seconds", defaultSeconds)
                val seconds = if (valLong > 0) {
                    valLong
                } else {
                    prefs.getInt("flutter.response_timeout_seconds", defaultSeconds.toInt()).toLong()
                }
                if (seconds > 0) seconds * 1000L else NativeConstants.DEFAULT_RESPONSE_TIMEOUT_MS
            } catch (_: Exception) {
                NativeConstants.DEFAULT_RESPONSE_TIMEOUT_MS
            }
        }

        fun scheduleAlarm(context: Context, commandId: Long, panelId: Long, triggerAtMs: Long) {
            val intent = Intent(context, CommandRetryReceiver::class.java).apply {
                action = ACTION_TIMEOUT_CHECK
                putExtra(EXTRA_PANEL_ID, panelId)
                putExtra(EXTRA_COMMAND_ID, commandId)
            }

            val pendingIntent = PendingIntent.getBroadcast(
                context,
                panelId.toInt(),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val exactAlarmAllowed = if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
                true
            } else {
                try {
                    alarmManager.canScheduleExactAlarms()
                } catch (error: Exception) {
                    Log.w(TAG, "Unable to check exact alarm access; using fallback", error)
                    false
                }
            }
            val exactScheduled = if (exactAlarmAllowed) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtMs,
                            pendingIntent
                        )
                    } else {
                        alarmManager.setExact(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtMs,
                            pendingIntent
                        )
                    }
                    true
                } catch (error: Exception) {
                    Log.w(TAG, "Exact alarm scheduling failed; using inexact fallback", error)
                    false
                }
            } else {
                Log.w(TAG, "Exact alarm access unavailable; using inexact fallback")
                false
            }

            if (!exactScheduled) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtMs,
                            pendingIntent
                        )
                    } else {
                        alarmManager.set(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtMs,
                            pendingIntent
                        )
                    }
                } catch (error: Exception) {
                    Log.e(TAG, "Failed to schedule inexact retry alarm", error)
                    return
                }
            }

            Log.i(
                TAG,
                "Scheduled ${if (exactScheduled) "exact" else "inexact"} timeout alarm " +
                    "for commandId=$commandId panelId=$panelId at $triggerAtMs"
            )
        }

        fun cancelAlarm(context: Context, panelId: Long) {
            val intent = Intent(context, CommandRetryReceiver::class.java).apply {
                action = ACTION_TIMEOUT_CHECK
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                panelId.toInt(),
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pendingIntent != null) {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
                Log.i(TAG, "Cancelled broadcast alarm for panelId=$panelId")
            }
        }

        fun scheduleCommandTimeout(
            context: Context,
            commandId: Long,
            panelId: Long,
            deadlineAt: Long
        ) {
            scheduleAlarm(context, commandId, panelId, deadlineAt)
            val waiting = CommandLocalDataSource.getActiveWaitingCommand(context, panelId)
            if (waiting?.id == commandId) {
                showCommandAttempt(context, waiting)
            } else {
                Log.w(TAG, "Could not load waiting command $commandId to create its progress notification")
            }
            CommandRetryService.startMonitoring(context.applicationContext)
        }

        fun onCommandResolved(context: Context, panelId: Long, resolvedCommandId: Long? = null) {
            resolvedCommandId?.let {
                NotificationManagerHelper.cancelCommandNotification(context, it)
            }
            cancelAlarm(context, panelId)
            val nextQueued = CommandLocalDataSource.getNextQueuedCommand(context, panelId)
            if (nextQueued != null) {
                dispatchCommand(context, nextQueued)
            }
            stopMonitoringIfIdle(context)
        }

        fun processAllActiveCommands(context: Context) {
            val active = CommandLocalDataSource.getAllActiveCommands(context)
            for (cmd in active) {
                if (cmd.status == "waiting") {
                    showCommandAttempt(context, cmd)
                    val now = System.currentTimeMillis()
                    val deadline = cmd.deadlineAt ?: now
                    if (now >= deadline) {
                        processTimeoutCheck(context, cmd.id, cmd.panelId)
                    } else {
                        scheduleAlarm(context, cmd.id, cmd.panelId, deadline)
                    }
                } else if (cmd.status == "queued") {
                    val waiting = CommandLocalDataSource.getActiveWaitingCommand(context, cmd.panelId)
                    if (waiting == null) {
                        dispatchCommand(context, cmd)
                    }
                }
            }
        }

        @Synchronized
        fun processTimeoutCheck(context: Context, commandId: Long, panelId: Long) {
            val waiting = CommandLocalDataSource.getActiveWaitingCommand(context, panelId)
            if (waiting == null) {
                cancelAlarm(context, panelId)
                NotificationManagerHelper.cancelCommandNotification(context, commandId)
                stopMonitoringIfIdle(context)
                return
            }

            if (waiting.id != commandId) {
                Log.i(
                    TAG,
                    "Ignoring stale timeout for commandId=$commandId; panel $panelId is waiting on ${waiting.id}"
                )
                waiting.deadlineAt?.let { scheduleAlarm(context, waiting.id, panelId, it) }
                showCommandAttempt(context, waiting)
                return
            }

            val now = System.currentTimeMillis()
            val deadline = waiting.deadlineAt ?: now
            if (now < deadline) {
                Log.i(TAG, "Timeout arrived early for commandId=$commandId; rescheduling for $deadline")
                scheduleAlarm(context, commandId, panelId, deadline)
                showCommandAttempt(context, waiting)
                return
            }

            Log.i(
                TAG,
                "Timeout triggered for commandId=$commandId panelId=$panelId attempt=${waiting.attempt}/${waiting.maxAttempts}"
            )

            if (waiting.attempt < waiting.maxAttempts) {
                dispatchCommand(context, waiting)
            } else {
                CommandLocalDataSource.updateCommandStatus(
                    context = context,
                    id = commandId,
                    status = "failed",
                    resolvedAt = System.currentTimeMillis()
                )
                SmsChannelManager.notifyCommandResolved(panelId)
                cancelAlarm(context, panelId)
                NotificationManagerHelper.cancelCommandNotification(context, commandId)

                val next = CommandLocalDataSource.getNextQueuedCommand(context, panelId)
                if (next != null) {
                    dispatchCommand(context, next)
                }
                stopMonitoringIfIdle(context)
            }
        }

        private fun dispatchCommand(context: Context, command: PendingCommandNative) {
            val nextAttempt = command.attempt + 1
            if (nextAttempt > command.maxAttempts) {
                Log.w(
                    TAG,
                    "Max attempts exceeded ($nextAttempt > ${command.maxAttempts}) for commandId=${command.id}"
                )
                CommandLocalDataSource.updateCommandStatus(
                    context, command.id, "failed", resolvedAt = System.currentTimeMillis()
                )
                SmsChannelManager.notifyCommandResolved(command.panelId)
                cancelAlarm(context, command.panelId)
                NotificationManagerHelper.cancelCommandNotification(context, command.id)
                onCommandResolved(context, command.panelId, command.id)
                return
            }

            val now = System.currentTimeMillis()
            val dynamicTimeoutMs = getDynamicTimeoutMs(context)
            val deadline = now + dynamicTimeoutMs

            val phoneNo = getPhoneNoForPanel(context, command.panelId)
            if (phoneNo.isNullOrEmpty()) {
                CommandLocalDataSource.updateCommandStatus(
                    context, command.id, "failed", resolvedAt = now
                )
                SmsChannelManager.notifyCommandResolved(command.panelId)
                cancelAlarm(context, command.panelId)
                NotificationManagerHelper.cancelCommandNotification(context, command.id)
                onCommandResolved(context, command.panelId, command.id)
                return
            }

            val formattedCommand = getFormattedCommandForPanel(
                context,
                command.panelId,
                command.command
            )
            if (formattedCommand == null) {
                CommandLocalDataSource.updateCommandStatus(
                    context, command.id, "failed", resolvedAt = now
                )
                SmsChannelManager.notifyCommandResolved(command.panelId)
                cancelAlarm(context, command.panelId)
                NotificationManagerHelper.cancelCommandNotification(context, command.id)
                onCommandResolved(context, command.panelId, command.id)
                return
            }

            val subId = getSelectedSubId(context)
            try {
                @Suppress("DEPRECATION")
                val smsManager: SmsManager = if (subId > 0) {
                    SmsManager.getSmsManagerForSubscriptionId(subId)
                } else {
                    SmsManager.getDefault()
                }

                val parts = smsManager.divideMessage(formattedCommand)
                if (parts.size > 1) {
                    smsManager.sendMultipartTextMessage(phoneNo, null, parts, null, null)
                } else {
                    smsManager.sendTextMessage(phoneNo, null, formattedCommand, null, null)
                }

                val persisted = CommandLocalDataSource.updateCommandStatus(
                    context = context,
                    id = command.id,
                    status = "waiting",
                    attempt = nextAttempt,
                    lastSentAt = now,
                    deadlineAt = deadline
                )
                if (!persisted) {
                    Log.e(TAG, "Failed to persist attempt $nextAttempt for commandId=${command.id}")
                }
                SmsChannelManager.notifyCommandResolved(command.panelId)

                scheduleAlarm(context, command.id, command.panelId, deadline)
                showCommandAttempt(
                    context,
                    command.copy(
                        status = "waiting",
                        attempt = nextAttempt,
                        lastSentAt = now,
                        deadlineAt = deadline
                    )
                )
                Log.i(
                    TAG,
                    "Native background dispatch succeeded for commandId=${command.id} phone=$phoneNo attempt=$nextAttempt/${command.maxAttempts} (Timeout: ${dynamicTimeoutMs}ms)"
                )
            } catch (error: Exception) {
                Log.e(TAG, "Native SMS dispatch failed for commandId=${command.id}", error)
                if (nextAttempt >= command.maxAttempts) {
                    CommandLocalDataSource.updateCommandStatus(
                        context,
                        command.id,
                        "failed",
                        resolvedAt = now
                    )
                    SmsChannelManager.notifyCommandResolved(command.panelId)
                    NotificationManagerHelper.cancelCommandNotification(context, command.id)
                    onCommandResolved(context, command.panelId, command.id)
                } else {
                    val retryDeadline = now + dynamicTimeoutMs
                    CommandLocalDataSource.updateCommandStatus(
                        context = context,
                        id = command.id,
                        status = "waiting",
                        attempt = nextAttempt,
                        lastSentAt = now,
                        deadlineAt = retryDeadline
                    )
                    scheduleAlarm(context, command.id, command.panelId, retryDeadline)
                    showCommandAttempt(
                        context,
                        command.copy(
                            status = "waiting",
                            attempt = nextAttempt,
                            lastSentAt = now,
                            deadlineAt = retryDeadline
                        )
                    )
                }
            }
        }

        private fun showCommandAttempt(context: Context, command: PendingCommandNative) {
            NotificationManagerHelper.showCommandAttempt(
                context = context,
                commandId = command.id,
                commandKey = command.commandKey,
                attempt = command.attempt,
                maxAttempts = command.maxAttempts,
                deadlineAt = command.deadlineAt
            )
        }

        private fun stopMonitoringIfIdle(context: Context) {
            if (CommandLocalDataSource.getAllActiveCommands(context).isEmpty()) {
                CommandRetryService.stopMonitoring(context.applicationContext)
            }
        }

        private fun getFormattedCommandForPanel(
            context: Context,
            panelId: Long,
            command: String
        ): String? {
            val database = DatabaseFactory.getDatabase(context, readOnly = true) ?: return null
            return try {
                database.use { db ->
                    db.query(
                        "site_master",
                        arrayOf("sms_protocol_type", "panel_user_id", "panel_pin"),
                        "id = ?",
                        arrayOf(panelId.toString()),
                        null,
                        null,
                        null,
                        "1"
                    ).use { cursor ->
                        if (!cursor.moveToFirst()) {
                            Log.e(TAG, "No site protocol found for panelId=$panelId")
                            return null
                        }

                        val protocol = cursor.getString(0)?.trim()?.lowercase().orEmpty()
                        val userId = cursor.getString(1)?.trim().orEmpty()
                        val pin = cursor.getString(2)?.trim()?.toIntOrNull()?.toString() ?: "0"
                        when (protocol) {
                            "passcode" ->
                                "${if (userId.isNotEmpty()) userId.padStart(1, '0') else ""}$pin $command"
                            "id-passcode" -> "$pin $command"
                            else -> command
                        }
                    }
                }
            } catch (error: Exception) {
                Log.e(TAG, "Failed to format retry command for panelId=$panelId", error)
                null
            }
        }

        private fun getSelectedSubId(context: Context): Int {
            return try {
                val prefs =
                    context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val valLong = prefs.getLong("flutter.selected_sim_sub_id", -1L)
                if (valLong > 0) valLong.toInt() else prefs.getInt(
                    "flutter.selected_sim_sub_id",
                    -1
                )
            } catch (_: Exception) {
                Log.w(TAG, "Error reading selected_sim_sub_id from SharedPreferences")
                -1
            }
        }

        private fun getPhoneNoForPanel(context: Context, panelId: Long): String? {
            return try {
                val dbPath = context.getDatabasePath("app_database.db").path
                val db = android.database.sqlite.SQLiteDatabase.openDatabase(
                    dbPath, null, android.database.sqlite.SQLiteDatabase.OPEN_READONLY
                )
                db.use { database ->
                    database.query(
                        "site_master",
                        arrayOf("sim_number"),
                        "id = ?",
                        arrayOf(panelId.toString()),
                        null, null, null
                    ).use { cursor ->
                        if (cursor.moveToFirst()) cursor.getString(0) else null
                    }
                }
            } catch (_: Exception) {
                Log.e(TAG, "Failed getPhoneNoForPanel")
                null
            }
        }
    }
}
