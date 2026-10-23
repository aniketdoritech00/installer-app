package com.doritech.di_cqur.sms

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.provider.Telephony
import android.telephony.SmsMessage
import android.util.Log
import com.doritech.di_cqur.domain.usecase.ProcessIncomingSmsUseCase
import java.util.concurrent.Executors

/**
 * Lightweight entry-point BroadcastReceiver for incoming SMS broadcasts.
 * Delegates execution to ProcessIncomingSmsUseCase in the domain layer.
 */
class SmsReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        val pendingResult = goAsync()
        var wakeLock: PowerManager.WakeLock? = null
        try {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            wakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "DiCqur:SmsReceiverWakeLock")
            wakeLock?.acquire(15000)
        } catch (_: Exception) {
            Log.e(TAG, "Failed to acquire WakeLock")
        }

        executor.execute {
            try {
                processIntent(context, intent)
            } catch (_: Exception) {
                Log.e(TAG, "Exception during SMS processing")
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

    private fun processIntent(context: Context, intent: Intent) {
        val messages = try {
            Telephony.Sms.Intents.getMessagesFromIntent(intent)
        } catch (_: Exception) {
            Log.e(TAG, "Failed to extract messages from intent")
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

            ProcessIncomingSmsUseCase.execute(context, sender, fullMessage.toString())
            return
        }

        val fullMessage = StringBuilder()
        var sender = ""
        for (sms in messages) {
            fullMessage.append(sms.messageBody)
            sender = sms.originatingAddress ?: ""
        }

        ProcessIncomingSmsUseCase.execute(context, sender, fullMessage.toString())
    }

    companion object {
        private const val TAG = "NativeSmsReceiver"
        private val executor = Executors.newSingleThreadExecutor()
    }
}
