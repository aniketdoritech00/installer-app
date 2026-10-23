package com.doritech.di_cqur.domain.usecase

import android.content.Context
import android.util.Log
import com.doritech.di_cqur.alerts.StatusReportManager
import com.doritech.di_cqur.data.local.AlertLocalDataSource
import com.doritech.di_cqur.data.local.CommandLocalDataSource
import com.doritech.di_cqur.data.local.SiteLocalDataSource
import com.doritech.di_cqur.domain.model.SmsCategory
import com.doritech.di_cqur.domain.parser.SmsClassifier
import com.doritech.di_cqur.presentation.notifications.NotificationManagerHelper
import com.doritech.di_cqur.sms.CommandRetryReceiver
import com.doritech.di_cqur.sms.SmsChannelManager

/**
 * Clean Architecture UseCase coordinating all incoming native SMS messages.
 */
object ProcessIncomingSmsUseCase {

    private const val TAG = "ProcessIncomingSms"

    fun execute(context: Context, sender: String, body: String) {
        if (sender.isBlank() || body.isBlank()) return

        Log.i(TAG, "Incoming SMS from [$sender]: $body")

        val siteName = SiteLocalDataSource.resolveSiteName(context, sender)
        val displaySiteName = siteName ?: "Security Panel"

        val panelId = CommandLocalDataSource.resolvePanelId(context, sender)
        if (panelId != null) {
            val resolvedId = CommandLocalDataSource.matchAndResolvePendingCommand(context, panelId, body)
            if (resolvedId != null) {
                Log.i(TAG, "Matched and resolved command $resolvedId natively for panel $panelId")
                CommandRetryReceiver.onCommandResolved(context, panelId)
                SmsChannelManager.notifyCommandResolved(panelId)
            }
        }

        val category = SmsClassifier.classify(body)

        // ALWAYS execute rules regardless of siteName lookup so NO emergency alarm is ever ignored in killed state!
        when (category) {
            SmsCategory.ALARM_EVENT -> {
                Log.i(TAG, "Executing ALARM_EVENT rule for [$sender] ($displaySiteName)")
                AlertLocalDataSource.persistAlert(context, sender, body)
                NotificationManagerHelper.showAlert(context, sender, displaySiteName, body)
            }
            SmsCategory.STATUS_REPORT -> {
                Log.i(TAG, "Executing STATUS_REPORT rule for [$sender] ($displaySiteName)")
                StatusReportManager.persistAndNotify(context, sender, displaySiteName, body)
            }
            SmsCategory.SYSTEM_RESET -> {
                Log.i(TAG, "Executing SYSTEM_RESET rule for [$sender] ($displaySiteName)")
                NotificationManagerHelper.cancelAlert(context)
                AlertLocalDataSource.persistReset(context, sender, body)
            }
            SmsCategory.OTHER -> {
                if (body.contains("DIGITALS ALERT", ignoreCase = true)) {
                    Log.i(TAG, "Logging general DIGITALS ALERT for [$sender]")
                    AlertLocalDataSource.persistCommandLog(context, sender, body)
                }
            }
        }

        // Notify Flutter active isolate if running
        SmsChannelManager.notifySmsReceived(sender, body)
    }
}
