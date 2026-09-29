package com.doritech.di_cqur.sms

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.provider.Telephony
import android.telephony.SmsMessage
import android.util.Log
import com.doritech.di_cqur.alerts.AlertStorageHelper
import com.doritech.di_cqur.alerts.NotificationHelper
import com.doritech.di_cqur.alerts.SiteLookupHelper
import java.util.concurrent.Executors

/**
 * Production-grade BroadcastReceiver for incoming SMS broadcasts.
 * Handles single/multi-part messages, bulk bursts sequentially via background Executor,
 * persists alert/command logs natively in SQLite, and forwards to Flutter MethodChannel.
 */
class SmsReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        val pendingResult = goAsync()
        var wakeLock: PowerManager.WakeLock? = null
        try {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            wakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "DiCqur:SmsReceiverWakeLock")
            wakeLock?.acquire(10000)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to acquire WakeLock: ${e.message}")
        }

        executor.execute {
            try {
                processIntent(context, intent)
            } catch (e: Exception) {
                Log.e(TAG, "Exception during SMS processing", e)
            } finally {
                try {
                    wakeLock?.let {
                        if (it.isHeld) it.release()
                    }
                } catch (_: Exception) {}
                pendingResult.finish()
            }
        }
    }

    private fun processIntent(context: Context, intent: Intent) {
        val messages = try {
            Telephony.Sms.Intents.getMessagesFromIntent(intent)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to extract messages from intent", e)
            null
        }

        if (messages.isNullOrEmpty()) {
            val bundle = intent.extras ?: return
            val pdus = bundle.get("pdus") as? Array<*> ?: return
            val fullMessage = StringBuilder()
            var sender = ""

            for (pdu in pdus) {
                @Suppress("DEPRECATION")
                val sms = SmsMessage.createFromPdu(pdu as ByteArray)
                fullMessage.append(sms.messageBody)
                sender = sms.originatingAddress ?: ""
            }

            processBody(context, sender, fullMessage.toString())
            return
        }

        val fullMessage = StringBuilder()
        var sender = ""
        for (sms in messages) {
            fullMessage.append(sms.messageBody)
            sender = sms.originatingAddress ?: ""
        }

        processBody(context, sender, fullMessage.toString())
    }

    private fun processBody(context: Context, sender: String, body: String) {
        if (sender.isBlank() || body.isBlank()) return

        Log.i(TAG, "Incoming SMS from [$sender]: $body")

        val siteName = SiteLookupHelper.resolveSiteName(context, sender) ?: "Security Panel"

        if (isAlert(body)) {
            AlertStorageHelper.persistAlert(context, sender, body)
            NotificationHelper.showAlert(context, sender, siteName, body)
        } else if (isReset(body)) {
            NotificationHelper.cancelAlert(context)
            AlertStorageHelper.persistReset(context, sender, body)
        } else if (body.contains("DIGITALS ALERT", ignoreCase = true)) {
            AlertStorageHelper.persistCommandLog(context, sender, body)
        }

        // Notify Flutter active isolate in real-time
        SmsChannelManager.notifySmsReceived(sender, body)
    }

    private fun isAlert(body: String): Boolean {
        val lower = body.lowercase()
        if (!lower.contains("digitals alert")) return false
        if (lower.contains("reset")) return false
        return body.contains("->")
    }

    private fun isReset(body: String): Boolean {
        val lower = body.lowercase()
        if (!lower.contains("digitals alert")) return false
        return lower.contains("reset")
    }

    companion object {
        private const val TAG = "NativeSmsReceiver"
        private val executor = Executors.newSingleThreadExecutor()
    }
}
