package com.doritech.installer.alerts

import android.content.Context
import android.util.Log
import com.doritech.installer.data.local.StatusLocalDataSource
import com.doritech.installer.domain.model.SmsCategory
import com.doritech.installer.domain.parser.SmsClassifier
import com.doritech.installer.domain.parser.ParsedStatusReport
import com.doritech.installer.domain.parser.StatusReportParser
import com.doritech.installer.presentation.notifications.NotificationManagerHelper
import com.doritech.installer.sms.SmsChannelManager

/**
 * Dedicated Manager delegating status report parsing, persistence to StatusLocalDataSource,
 * and conditional notification posting.
 */
object StatusReportManager {

    private const val TAG = "StatusReportManager"

    @JvmStatic
    fun isStatusReport(body: String): Boolean {
        return SmsClassifier.classify(body) == SmsCategory.STATUS_REPORT
    }

    @JvmStatic
    fun persistAndNotify(context: Context, sender: String, siteName: String, body: String): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        Log.i(TAG, "Processing status report for sender=$sender, siteName=$siteName")

        val persisted = persistPanelResponse(
            context,
            sender,
            siteName,
            body,
            StatusReportParser.parse(body)
        )

        // Post status notifications only while Flutter is not active in the foreground.
        if (SmsChannelManager.isAppInForeground() == false) {
            NotificationManagerHelper.showStatusNotification(context, sender, siteName, body)
            Log.i(TAG, "Posted status notification for killed/closed/background app state ($siteName)")
        } else {
            Log.i(TAG, "App is active in Foreground - skipping status notification ($siteName)")
        }

        return persisted
    }

    @JvmStatic
    fun persistPanelResponse(
        context: Context,
        sender: String,
        siteName: String,
        body: String,
        parsed: ParsedStatusReport
    ): Boolean {
        if (sender.isBlank() || body.isBlank()) return false

        val persisted = StatusLocalDataSource.persistStatusReport(context, sender, body, parsed)
        if (!persisted) {
            Log.e(TAG, "Failed to persist panel response from [$sender] ($siteName)")
        }
        return persisted
    }
}
