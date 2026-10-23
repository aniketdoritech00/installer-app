package com.doritech.di_cqur.sms

import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.IBinder
import android.util.Log

/**
 * Foreground / background service wrapper that delegates command checks
 * to CommandRetryReceiver.
 */
class CommandRetryService : Service() {

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val safeIntent: Intent? = intent
        if (safeIntent != null) {
            val panelId = safeIntent.getLongExtra(CommandRetryReceiver.EXTRA_PANEL_ID, -1L)
            val commandId = safeIntent.getLongExtra(CommandRetryReceiver.EXTRA_COMMAND_ID, -1L)
            val action = safeIntent.action

            Log.i(TAG, "CommandRetryService onStartCommand action=$action panelId=$panelId commandId=$commandId")

            if (commandId != -1L && panelId != -1L) {
                CommandRetryReceiver.processTimeoutCheck(this, commandId, panelId)
            } else {
                CommandRetryReceiver.processAllActiveCommands(this)
            }
        }

        stopSelf()
        return START_NOT_STICKY
    }

    companion object {
        private const val TAG = "CommandRetryService"

        const val ACTION_SCHEDULE_RETRY = CommandRetryReceiver.ACTION_SCHEDULE_RETRY
        const val ACTION_TIMEOUT_CHECK = CommandRetryReceiver.ACTION_TIMEOUT_CHECK
        const val ACTION_CANCEL_PANEL = CommandRetryReceiver.ACTION_CANCEL_PANEL
        const val ACTION_CHECK_ALL = CommandRetryReceiver.ACTION_CHECK_ALL

        const val EXTRA_PANEL_ID = CommandRetryReceiver.EXTRA_PANEL_ID
        const val EXTRA_COMMAND_ID = CommandRetryReceiver.EXTRA_COMMAND_ID

        fun scheduleAlarm(context: Context, commandId: Long, panelId: Long, triggerAtMs: Long) {
            CommandRetryReceiver.scheduleAlarm(context, commandId, panelId, triggerAtMs)
        }

        fun cancelAlarm(context: Context, panelId: Long) {
            CommandRetryReceiver.cancelAlarm(context, panelId)
        }

        fun onCommandResolved(context: Context, panelId: Long) {
            CommandRetryReceiver.onCommandResolved(context, panelId)
        }

        fun processAllActiveCommands(context: Context) {
            CommandRetryReceiver.processAllActiveCommands(context)
        }

        fun processTimeoutCheck(context: Context, commandId: Long, panelId: Long) {
            CommandRetryReceiver.processTimeoutCheck(context, commandId, panelId)
        }
    }
}
