package com.doritech.di_cqur.sms

import android.app.AlarmManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.telephony.SmsManager
import android.util.Log

class CommandRetryService : Service() {

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        val panelId = intent?.getLongExtra(EXTRA_PANEL_ID, -1L) ?: -1L
        val commandId = intent?.getLongExtra(EXTRA_COMMAND_ID, -1L) ?: -1L

        Log.i(
            TAG,
            "CommandRetryService onStartCommand action=$action panelId=$panelId commandId=$commandId"
        )

        when (action) {
            ACTION_SCHEDULE_RETRY, ACTION_TIMEOUT_CHECK -> {
                if (commandId != -1L && panelId != -1L) {
                    processTimeoutCheck(this, commandId, panelId)
                } else {
                    processAllActiveCommands(this)
                }
            }

            ACTION_CANCEL_PANEL -> {
                if (panelId != -1L) {
                    cancelAlarm(this, panelId)
                }
            }

            ACTION_CHECK_ALL -> {
                processAllActiveCommands(this)
            }
        }

        stopSelf()
        return START_NOT_STICKY
    }

    companion object {
        private const val TAG = "CommandRetryService"

        const val ACTION_SCHEDULE_RETRY = "com.doritech.di_cqur.sms.ACTION_SCHEDULE_RETRY"
        const val ACTION_TIMEOUT_CHECK = "com.doritech.di_cqur.sms.ACTION_TIMEOUT_CHECK"
        const val ACTION_CANCEL_PANEL = "com.doritech.di_cqur.sms.ACTION_CANCEL_PANEL"
        const val ACTION_CHECK_ALL = "com.doritech.di_cqur.sms.ACTION_CHECK_ALL"

        const val EXTRA_PANEL_ID = "extra_panel_id"
        const val EXTRA_COMMAND_ID = "extra_command_id"

        fun scheduleAlarm(context: Context, commandId: Long, panelId: Long, triggerAtMs: Long) {
            val intent = Intent(context, CommandRetryService::class.java).apply {
                action = ACTION_TIMEOUT_CHECK
                putExtra(EXTRA_PANEL_ID, panelId)
                putExtra(EXTRA_COMMAND_ID, commandId)
            }

            val pendingIntent = PendingIntent.getService(
                context,
                panelId.toInt(),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMs,
                    pendingIntent
                )
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pendingIntent)
            }

            Log.i(
                TAG,
                "Scheduled timeout alarm for commandId=$commandId panelId=$panelId at $triggerAtMs"
            )
        }

        fun cancelAlarm(context: Context, panelId: Long) {
            val intent = Intent(context, CommandRetryService::class.java).apply {
                action = ACTION_TIMEOUT_CHECK
            }
            val pendingIntent = PendingIntent.getService(
                context,
                panelId.toInt(),
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pendingIntent != null) {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
                Log.i(TAG, "Cancelled alarm for panelId=$panelId")
            }
        }

        fun onCommandResolved(context: Context, panelId: Long) {
            cancelAlarm(context, panelId)
            // Pump next command for panel if any
            val nextQueued = PendingCommandDatabaseHelper.getNextQueuedCommand(context, panelId)
            if (nextQueued != null) {
                dispatchCommand(context, nextQueued)
            }
        }

        fun processAllActiveCommands(context: Context) {
            val active = PendingCommandDatabaseHelper.getAllActiveCommands(context)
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
                    val waiting =
                        PendingCommandDatabaseHelper.getActiveWaitingCommand(context, cmd.panelId)
                    if (waiting == null) {
                        dispatchCommand(context, cmd)
                    }
                }
            }
        }

        fun processTimeoutCheck(context: Context, commandId: Long, panelId: Long) {
            val waiting = PendingCommandDatabaseHelper.getActiveWaitingCommand(context, panelId)
            if (waiting == null || waiting.id != commandId) {
                // Command was resolved or changed
                cancelAlarm(context, panelId)
                return
            }

            Log.i(
                TAG,
                "Timeout triggered for commandId=$commandId panelId=$panelId attempt=${waiting.attempt}/${waiting.maxAttempts}"
            )

            if (waiting.attempt < waiting.maxAttempts) {
                // Retry sending
                dispatchCommand(context, waiting)
            } else {
                // Max attempts reached - mark FAILED
                PendingCommandDatabaseHelper.updateCommandStatus(
                    context = context,
                    id = commandId,
                    status = "failed",
                    resolvedAt = System.currentTimeMillis()
                )
                SmsChannelManager.notifyCommandResolved(panelId)
                cancelAlarm(context, panelId)

                // Pump next queued
                val next = PendingCommandDatabaseHelper.getNextQueuedCommand(context, panelId)
                if (next != null) {
                    dispatchCommand(context, next)
                }
            }
        }

        private fun dispatchCommand(context: Context, command: PendingCommandNative) {
            val nextAttempt = command.attempt + 1
            if (nextAttempt > command.maxAttempts) {
                Log.w(TAG, "Max attempts exceeded ($nextAttempt > ${command.maxAttempts}) for commandId=${command.id}")
                PendingCommandDatabaseHelper.updateCommandStatus(
                    context, command.id, "failed", resolvedAt = System.currentTimeMillis()
                )
                SmsChannelManager.notifyCommandResolved(command.panelId)
                cancelAlarm(context, command.panelId)
                return
            }

            val now = System.currentTimeMillis()
            val deadline = now + 10000L // 10 seconds timeout

            val phoneNo = getPhoneNoForPanel(context, command.panelId)
            if (phoneNo.isNullOrEmpty()) {
                PendingCommandDatabaseHelper.updateCommandStatus(
                    context, command.id, "failed", resolvedAt = now
                )
                return
            }

            // Send SMS via SmsManager natively using user's selected primary SIM subId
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

                PendingCommandDatabaseHelper.updateCommandStatus(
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
                    "Native dispatch succeeded for commandId=${command.id} phone=$phoneNo attempt=$nextAttempt/${command.maxAttempts}"
                )
            } catch (e: Exception) {
                Log.e(TAG, "Native SMS dispatch failed for commandId=${command.id}", e)
                if (nextAttempt >= command.maxAttempts) {
                    PendingCommandDatabaseHelper.updateCommandStatus(
                        context,
                        command.id,
                        "failed",
                        resolvedAt = now
                    )
                    SmsChannelManager.notifyCommandResolved(command.panelId)
                } else {
                    // Retry immediately
                    dispatchCommand(context, command.copy(attempt = nextAttempt))
                }
            }
        }

        private fun getSelectedSubId(context: Context): Int {
            return try {
                val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val valLong = prefs.getLong("flutter.selected_sim_sub_id", -1L)
                if (valLong > 0) valLong.toInt() else prefs.getInt("flutter.selected_sim_sub_id", -1)
            } catch (e: Exception) {
                Log.w(TAG, "Error reading selected_sim_sub_id from SharedPreferences", e)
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
            } catch (e: Exception) {
                Log.e(TAG, "Failed getPhoneNoForPanel", e)
                null
            }
        }
    }
}
