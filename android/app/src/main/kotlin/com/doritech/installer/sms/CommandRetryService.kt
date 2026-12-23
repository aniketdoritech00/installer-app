package com.doritech.installer.sms

import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.IBinder
import android.util.Log
import com.doritech.installer.core.NativeConstants
import com.doritech.installer.data.local.CommandLocalDataSource
import com.doritech.installer.presentation.notifications.NotificationManagerHelper

/**
 * Keeps native command retry monitoring alive while the Flutter activity is closed.
 */
class CommandRetryService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private val monitorRunnable = object : Runnable {
        override fun run() {
            try {
                CommandRetryReceiver.processAllActiveCommands(this@CommandRetryService)
                if (CommandLocalDataSource.getAllActiveCommands(this@CommandRetryService).isEmpty()) {
                    stopSelf()
                } else {
                    handler.postDelayed(this, MONITOR_INTERVAL_MS)
                }
            } catch (error: Exception) {
                Log.e(TAG, "Failed while monitoring pending command retries", error)
                handler.postDelayed(this, MONITOR_INTERVAL_MS)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.i(TAG, "CommandRetryService started action=${intent?.action}")
        startForeground(
            NativeConstants.COMMAND_NOTIFICATION_ID,
            NotificationManagerHelper.buildCommandServiceNotification(this)
        )
        CommandRetryReceiver.processAllActiveCommands(this)
        if (CommandLocalDataSource.getAllActiveCommands(this).isEmpty()) {
            stopSelf(startId)
        } else {
            handler.removeCallbacks(monitorRunnable)
            handler.postDelayed(monitorRunnable, MONITOR_INTERVAL_MS)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(monitorRunnable)
        NotificationManagerHelper.cancelCommandProcessing(this)
        super.onDestroy()
    }

    companion object {
        private const val TAG = "CommandRetryService"
        private const val MONITOR_INTERVAL_MS = 1000L

        const val ACTION_SCHEDULE_RETRY = CommandRetryReceiver.ACTION_SCHEDULE_RETRY
        const val ACTION_TIMEOUT_CHECK = CommandRetryReceiver.ACTION_TIMEOUT_CHECK
        const val ACTION_CANCEL_PANEL = CommandRetryReceiver.ACTION_CANCEL_PANEL
        const val ACTION_CHECK_ALL = CommandRetryReceiver.ACTION_CHECK_ALL

        const val EXTRA_PANEL_ID = CommandRetryReceiver.EXTRA_PANEL_ID
        const val EXTRA_COMMAND_ID = CommandRetryReceiver.EXTRA_COMMAND_ID

        fun startMonitoring(context: Context) {
            val intent = Intent(context, CommandRetryService::class.java).apply {
                action = ACTION_CHECK_ALL
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stopMonitoring(context: Context) {
            context.stopService(Intent(context, CommandRetryService::class.java))
            NotificationManagerHelper.cancelCommandProcessing(context)
        }

        fun scheduleAlarm(context: Context, commandId: Long, panelId: Long, triggerAtMs: Long) {
            CommandRetryReceiver.scheduleAlarm(context, commandId, panelId, triggerAtMs)
        }

        fun cancelAlarm(context: Context, panelId: Long) {
            CommandRetryReceiver.cancelAlarm(context, panelId)
        }

        fun onCommandResolved(context: Context, panelId: Long, commandId: Long? = null) {
            CommandRetryReceiver.onCommandResolved(context, panelId, commandId)
        }

        fun processAllActiveCommands(context: Context) {
            CommandRetryReceiver.processAllActiveCommands(context)
        }

        fun processTimeoutCheck(context: Context, commandId: Long, panelId: Long) {
            CommandRetryReceiver.processTimeoutCheck(context, commandId, panelId)
        }
    }
}
