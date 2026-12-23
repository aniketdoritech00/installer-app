package com.doritech.installer.domain.usecase

import android.content.Context
import android.util.Log
import com.doritech.installer.alerts.StatusReportManager
import com.doritech.installer.data.local.AlertLocalDataSource
import com.doritech.installer.data.local.CommandLocalDataSource
import com.doritech.installer.data.local.IncomingSmsInboxLocalDataSource
import com.doritech.installer.data.local.PanelUserLocalDataSource
import com.doritech.installer.data.local.SiteLocalDataSource
import com.doritech.installer.domain.model.SmsCategory
import com.doritech.installer.domain.parser.SmsClassifier
import com.doritech.installer.domain.parser.StatusReportParser
import com.doritech.installer.presentation.notifications.NotificationManagerHelper
import com.doritech.installer.sms.CommandRetryReceiver
import com.doritech.installer.sms.SmsChannelManager

/**
 * Clean Architecture UseCase coordinating all incoming native SMS messages.
 */
object ProcessIncomingSmsUseCase {

    private const val TAG = "ProcessIncomingSms"

    fun execute(context: Context, sender: String, body: String) {
        if (sender.isBlank() || body.isBlank()) return

        Log.i(TAG, "Incoming SMS from [$sender]: $body")
        val isPanelResponse = body.contains(
            Regex("""DIGITALS\s+ALERT""", RegexOption.IGNORE_CASE)
        ) || (
            body.contains("RESET", ignoreCase = true) &&
                (body.contains("SYSTEM", ignoreCase = true) ||
                    body.contains("PANEL", ignoreCase = true) ||
                    body.contains("CQUR", ignoreCase = true))
            )
        val siteName = SiteLocalDataSource.resolveSiteName(context, sender)
        if (siteName == null) {
            Log.i(TAG, "Ignoring SMS from unregistered or disabled panel [$sender]")
            return
        }

        val inboxId = if (isPanelResponse) {
            IncomingSmsInboxLocalDataSource.enqueue(context, sender, body)
        } else {
            null
        }
        if (isPanelResponse && inboxId == null) {
            Log.e(TAG, "Incoming SMS from [$sender] could not be saved to the replay inbox")
        }

        val displaySiteName = siteName

        val panelId = CommandLocalDataSource.resolvePanelId(context, sender)
        var resolvedCommandId: Long? = null
        var isPanelUserFetch = false
        if (panelId != null) {
            isPanelUserFetch = CommandLocalDataSource
                .getActiveWaitingCommand(context, panelId)
                ?.commandKey
                ?.lowercase()
                ?.replace("_", "")
                ?.let { it == "testusp" } == true
            resolvedCommandId =
                CommandLocalDataSource.matchAndResolvePendingCommand(context, panelId, body)
        }

        if (isPanelUserFetch && !PanelUserLocalDataSource.persistResponse(context, sender, body)) {
            Log.e(TAG, "Failed to persist panel-user response for pending fetch from [$sender]")
        }

        val category = SmsClassifier.classify(body)

        when (category) {
            SmsCategory.ZONE_FAULT -> {
                Log.i(TAG, "Executing ZONE_FAULT notification rule for [$sender] ($displaySiteName)")
                NotificationManagerHelper.showZoneFaultNotification(
                    context,
                    sender,
                    displaySiteName,
                    body
                )
            }
            SmsCategory.ALARM_EVENT -> {
                Log.i(TAG, "Executing ALARM_EVENT rule for [$sender] ($displaySiteName)")
                if (!AlertLocalDataSource.persistAlert(context, sender, body)) {
                    Log.e(TAG, "Failed to persist alarm SMS from [$sender]")
                }
                NotificationManagerHelper.showAlert(context, sender, displaySiteName, body)
            }
            SmsCategory.STATUS_REPORT -> {
                Log.i(TAG, "Executing STATUS_REPORT rule for [$sender] ($displaySiteName)")
                StatusReportManager.persistAndNotify(context, sender, displaySiteName, body)
            }
            SmsCategory.SYSTEM_RESET -> {
                Log.i(TAG, "Executing SYSTEM_RESET rule for [$sender] ($displaySiteName)")
                NotificationManagerHelper.cancelAlert(context)
                NotificationManagerHelper.cancelZoneFaultNotifications(context)
                if (!AlertLocalDataSource.persistReset(context, sender, body)) {
                    Log.e(TAG, "Failed to persist reset SMS from [$sender]")
                }
            }
            SmsCategory.OTHER -> {
                if (siteName != null) {
                    Log.i(TAG, "Persisting incoming panel response for [$sender]")
                    if (!StatusReportManager.persistPanelResponse(
                            context,
                            sender,
                            displaySiteName,
                            body,
                            StatusReportParser.parse(body)
                        )
                    ) {
                        Log.e(TAG, "Failed to persist incoming panel response from [$sender]")
                    }
                }
            }
        }

        if (resolvedCommandId != null && panelId != null) {
            Log.i(TAG, "Matched and resolved command $resolvedCommandId natively for panel $panelId")
            CommandRetryReceiver.onCommandResolved(context, panelId, resolvedCommandId)
            SmsChannelManager.notifyCommandResolved(panelId)
        }

        // Notify Flutter active isolate if running
        SmsChannelManager.notifySmsReceived(sender, body, inboxId)
    }
}
