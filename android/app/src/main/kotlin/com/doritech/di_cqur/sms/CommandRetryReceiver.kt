package com.doritech.di_cqur.sms

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.telephony.SmsManager
import android.util.Log
import com.doritech.di_cqur.core.NativeConstants
import com.doritech.di_cqur.data.local.CommandLocalDataSource
import com.doritech.di_cqur.presentation.notifications.NotificationManagerHelper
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
        } catch (_: Exception) {
            Log.e(TAG, "Failed to acquire WakeLock")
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
            } catch (_: Exception) {
                Log.e(TAG, "Error in CommandRetryReceiver background execution")
            } finally {
                try {
                    wakeLock?.let {
                        if (it.isHeld) it.release()
                    }
                } catch (_: Exception) {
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
                val valLong = prefs.getLong("flutter.response_timeout_seconds", 20L)
                val seconds = if (valLong > 0) valLong else prefs.getInt("flutter.response_timeout_seconds", 20).toLong()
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
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMs,
                        pendingIntent
                    )
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pendingIntent)
                }
            } catch (_: Exception) {
                Log.w(TAG, "Failed exact alarm, attempting fallback")
                try {
                    alarmManager.setExact(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMs,
                        pendingIntent
                    )
                } catch (_: Exception) {
                    Log.e(TAG, "Failed fallback alarm")
                }
            }

            Log.i(
                TAG,
                "Scheduled timeout broadcast alarm for commandId=$commandId panelId=$panelId at $triggerAtMs"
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

        fun onCommandResolved(context: Context, panelId: Long) {
            cancelAlarm(context, panelId)
            val active = CommandLocalDataSource.getAllActiveCommands(context)
            if (active.isEmpty()) {
                NotificationManagerHelper.cancelCommandProcessing(context)
            }
            val nextQueued = CommandLocalDataSource.getNextQueuedCommand(context, panelId)
            if (nextQueued != null) {
                dispatchCommand(context, nextQueued)
            }
        }

        fun processAllActiveCommands(context: Context) {
            val active = CommandLocalDataSource.getAllActiveCommands(context)
            for (cmd in active) {
                if (cmd.status == "waiting") {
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

        fun processTimeoutCheck(context: Context, commandId: Long, panelId: Long) {
            val waiting = CommandLocalDataSource.getActiveWaitingCommand(context, panelId)
            if (waiting == null || waiting.id != commandId) {
                cancelAlarm(context, panelId)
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
                val active = CommandLocalDataSource.getAllActiveCommands(context)
                if (active.isEmpty()) {
                    NotificationManagerHelper.cancelCommandProcessing(context)
                }

                val next = CommandLocalDataSource.getNextQueuedCommand(context, panelId)
                if (next != null) {
                    dispatchCommand(context, next)
                }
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
                val active = CommandLocalDataSource.getAllActiveCommands(context)
                if (active.isEmpty()) {
                    NotificationManagerHelper.cancelCommandProcessing(context)
                }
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
                val active = CommandLocalDataSource.getAllActiveCommands(context)
                if (active.isEmpty()) {
                    NotificationManagerHelper.cancelCommandProcessing(context)
                }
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

                val parts = smsManager.divideMessage(command.command)
                if (parts.size > 1) {
                    smsManager.sendMultipartTextMessage(phoneNo, null, parts, null, null)
                } else {
                    smsManager.sendTextMessage(phoneNo, null, command.command, null, null)
                }

                CommandLocalDataSource.updateCommandStatus(
                    context = context,
                    id = command.id,
                    status = "waiting",
                    attempt = nextAttempt,
                    lastSentAt = now,
                    deadlineAt = deadline
                )
                SmsChannelManager.notifyCommandResolved(command.panelId)

                scheduleAlarm(context, command.id, command.panelId, deadline)
                Log.i(
                    TAG,
                    "Native background dispatch succeeded for commandId=${command.id} phone=$phoneNo attempt=$nextAttempt/${command.maxAttempts} (Timeout: ${dynamicTimeoutMs}ms)"
                )
            } catch (_: Exception) {
                Log.e(TAG, "Native SMS dispatch failed for commandId=${command.id}")
                if (nextAttempt >= command.maxAttempts) {
                    CommandLocalDataSource.updateCommandStatus(
                        context,
                        command.id,
                        "failed",
                        resolvedAt = now
                    )
                    SmsChannelManager.notifyCommandResolved(command.panelId)
                    val active = CommandLocalDataSource.getAllActiveCommands(context)
                    if (active.isEmpty()) {
                        NotificationManagerHelper.cancelCommandProcessing(context)
                    }
                } else {
                    scheduleAlarm(context, command.id, command.panelId, now + 3000L)
                }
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
